import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'l10n.dart';
import 'models.dart';
import 'native.dart';

export 'models.dart' show Dose, Person;

/// App state, kept in memory and saved as one JSON file on the device.
class AppStore extends ChangeNotifier {
  static const _file = 'viki.json';
  static const _unreadable = 'viki-unreadable.json';

  /// Empty before the first start is completed.
  List<Person> people = [];
  String? _active;

  /// The family member on screen.
  Person get person =>
      people.firstWhere((p) => p.id == _active, orElse: () => people.first);

  /// `null` follows the device.
  String? language;
  String theme = 'system';

  /// Pounds and inches; `null` follows the country of the device.
  bool? imperial;

  /// Blood glucose in mmol/L instead of mg/dL.
  bool mmol = false;

  /// Lets Android back up the records to the Google account of the user.
  bool cloud = false;

  /// Medicine reminders on or off, and repeated while a dose is open.
  bool reminders = true, repeat = true;

  /// True if the data file could not be read at the start.
  bool loadFailed = false;

  /// True while the last save failed; the shell reports it.
  final saveFailed = ValueNotifier(false);
  Future<void> _pending = Future.value();

  bool get usesImperial =>
      imperial ??
      const {'US', 'LR', 'MM'}.contains(
          WidgetsBinding.instance.platformDispatcher.locale.countryCode);

  Future<void> load() async {
    String? raw;
    try {
      raw = await Native.read(_file);
      if (raw == null || raw.isEmpty) return;
      _fromJson(jsonDecode(raw));
    } catch (e) {
      debugPrint('Unreadable data file: $e');
      loadFailed = true;
      _reset();
      // Keep the unreadable file aside instead of overwriting it.
      if (raw != null) await Native.write(_unreadable, raw);
      return;
    }
    await drainInbox();
    _syncReminders();
  }

  void _reset() {
    people = [];
    _active = null;
  }

  static List<Person> _peopleOf(Json j) => j['people'] != null
      ? [for (final p in j['people'] as List) Person.fromJson(p)]
      : j['profile'] == null && (j['meds'] as List).isEmpty
          ? []
          : [Person.fromV1(j)];

  void _fromJson(Json j) {
    // Parsed first, so that a bad file changes nothing.
    final loaded = _peopleOf(j);
    final t = j['theme'];
    people = loaded;
    _active = j['active'];
    language = L10n.languages.containsKey(j['language']) ? j['language'] : null;
    theme = const {'light', 'dark'}.contains(t) ? t : 'system';
    reminders = j['reminders'] ?? true;
    repeat = j['repeat'] ?? true;
    imperial = j['imperial'];
    mmol = j['mmol'] ?? false;
    cloud = j['cloud'] ?? false;
  }

  Json _toJson() => {
        'version': 2,
        'language': language,
        'theme': theme,
        'imperial': imperial,
        'mmol': mmol,
        'cloud': cloud,
        'reminders': reminders,
        'repeat': repeat,
        'active': _active,
        'people': people,
      };

  void _changed() {
    notifyListeners();
    final data = jsonEncode(_toJson());
    _pending = _pending
        .then((_) => Native.write(_file, data))
        .then((_) => saveFailed.value = false,
            onError: (Object _) => saveFailed.value = true);
    _syncReminders();
  }

  // Backup

  String backup() => const JsonEncoder.withIndent(' ').convert(_toJson());

  /// Replaces everything; throws and changes nothing if the file is not a
  /// Viki backup.
  void restore(String data) {
    final j = jsonDecode(data) as Json;
    if (_peopleOf(j).isEmpty) throw const FormatException('No records');
    // Consent is given per phone and does not come from a file.
    final consent = cloud;
    _fromJson(j);
    cloud = consent;
    loadFailed = false;
    _changed();
  }

  /// Records the doses that were confirmed in a notification.
  Future<void> drainInbox() async {
    try {
      final entries = jsonDecode(await Native.readInbox()) as List;
      if (entries.isEmpty) return;
      for (final e in entries) {
        final id = e['id'] as String;
        for (final p in people) {
          if (p.meds.any((m) => id.startsWith('${m.id}@'))) {
            p.setTaken(DateTime.parse(e['day']), id, e['at']);
          }
        }
      }
      _changed();
      await _pending;
      if (!saveFailed.value) await Native.clearInbox(entries.length);
    } catch (e) {
      debugPrint('Inbox not read: $e');
    }
  }

  // People

  void addPerson(Person p) {
    people = [...people, p];
    _active = p.id;
    _changed();
  }

  void selectPerson(Person p) {
    _active = p.id;
    _changed();
  }

  void removePerson(Person p) {
    people = people.where((x) => x.id != p.id).toList();
    _changed();
  }

  /// Changes one person, then saves and repaints.
  void update(void Function(Person p) change, [Person? target]) {
    change(target ?? person);
    _changed();
  }

  // Medicines

  void toggleTaken(DateTime day, Dose d) => update((p) => p.setTaken(
      day,
      Person.doseKey(d.med, d.minutes),
      p.isTaken(day, d) ? null : DateTime.now().millisecondsSinceEpoch));

  /// Hands the whole schedule to the system. A dose already taken today is
  /// not announced again before tomorrow.
  void _syncReminders() {
    final l = L10n(language ??
        L10n.resolve(WidgetsBinding.instance.platformDispatcher.locales)
            .languageCode);
    final today = dayOf(DateTime.now());
    final tomorrow = addDays(today, 1).millisecondsSinceEpoch;
    final items = <Map<String, Object>>[];
    for (final p in people) {
      final who = people.length > 1 && p.name.isNotEmpty ? '${p.name} · ' : '';
      for (final m in p.meds) {
        final plan = m.plan;
        if (!plan.hasTimes || (m.until?.isBefore(today) ?? false)) continue;
        final left = m.daysLeft;
        for (final t in plan.times) {
          items.add({
            'id': Person.doseKey(m, t),
            'name': '$who${m.name}',
            'title': '$who${l.reminderTitle(m.name)}',
            'body': [
              if (m.dose.isNotEmpty) m.dose,
              if (left != null && left <= lowStockDays) l.daysLeft(left),
            ].join(' · '),
            'minutes': t,
            'days': plan.kind == PlanKind.weekly
                ? plan.weekdays.toList()
                : const [1, 2, 3, 4, 5, 6, 7],
            'every': plan.kind == PlanKind.interval ? plan.every : 1,
            'anchor': epochDay(plan.anchor),
            'from': epochDay(plan.from),
            'until': m.until == null ? 1 << 30 : epochDay(m.until!),
            'notBefore':
                p.isTaken(today, (med: m, minutes: t)) ? tomorrow : 0,
          });
        }
      }
    }
    Native.syncReminders(items, {
      'on': reminders,
      'repeat': repeat,
      'cloud': cloud,
      'channel': l.reminders,
      'taken': l.markTaken,
      'snooze': l.snooze,
      'next': l.nextDose,
      'none': l.noNextDose,
    }).onError((e, _) => debugPrint('Reminders not scheduled: $e'));
  }

  // Settings

  void set(void Function(AppStore s) change) {
    change(this);
    _changed();
  }

  void wipe() {
    _reset();
    cloud = false;
    _changed();
    // Also clear the copy that load() may have set aside.
    _pending = _pending
        .then((_) => Native.write(_unreadable, ''))
        .onError((_, _) => saveFailed.value = true);
  }
}

/// A medicine is reported as running low from here on.
const lowStockDays = 7;

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);
}

extension AppContext on BuildContext {
  AppStore get store =>
      dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
  L10n get l => L10n.of(this);
}
