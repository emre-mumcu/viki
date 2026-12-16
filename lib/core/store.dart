import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'bmi.dart';
import 'l10n.dart';
import 'models.dart';
import 'native.dart';

/// One planned intake.
typedef Dose = ({Medication med, int minutes});

/// App state, kept in memory and saved as one JSON file on the device.
class AppStore extends ChangeNotifier {
  static const _file = 'viki.json';
  static const _unreadable = 'viki-unreadable.json';

  Profile? profile;

  /// Ascending by day.
  List<WeightEntry> weights = [];
  List<Medication> meds = [];

  /// Taken doses per day as `medicationId@minutes`.
  Map<String, Set<String>> taken = {};

  /// `null` follows the device.
  String? language;
  String theme = 'system';

  /// Medicine reminders on or off.
  bool reminders = true;

  /// True while the last save failed; the shell reports it.
  final saveFailed = ValueNotifier(false);
  Future<void> _pending = Future.value();

  Future<void> load() async {
    final raw = await Native.read(_file);
    if (raw == null || raw.isEmpty) return;
    try {
      _fromJson(jsonDecode(raw));
      _syncReminders();
    } catch (e) {
      debugPrint('Unreadable data file: $e');
      // Keep the unreadable file aside instead of overwriting it.
      await Native.write(_unreadable, raw);
      _reset();
    }
  }

  void _reset() {
    profile = null;
    weights = [];
    meds = [];
    taken = {};
  }

  void _fromJson(Json j) {
    language = j['language'];
    theme = j['theme'] ?? 'system';
    reminders = j['reminders'] ?? true;
    profile = j['profile'] == null ? null : Profile.fromJson(j['profile']);
    weights = [for (final w in j['weights']) WeightEntry.fromJson(w)];
    meds = [for (final m in j['meds']) Medication.fromJson(m)];
    taken = {
      for (final e in (j['taken'] as Json).entries)
        e.key: Set<String>.from(e.value)
    };
  }

  Json _toJson() => {
        'version': 1,
        'language': language,
        'theme': theme,
        'reminders': reminders,
        'profile': profile?.toJson(),
        'weights': weights,
        'meds': meds,
        'taken': {for (final e in taken.entries) e.key: e.value.toList()},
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

  // Profile and weight

  double? get currentKg => weights.lastOrNull?.kg;

  BmiResult? get bmi => weights.isEmpty
      ? null
      : BmiResult.compute(
          sex: profile!.sex,
          birth: profile!.birth,
          heightCm: profile!.heightCm,
          weightKg: currentKg!);

  BmiResult bmiOf(WeightEntry e) {
    final p = profile!;
    BmiResult at(double cm) => BmiResult.compute(
        sex: p.sex, birth: p.birth, heightCm: cm, weightKg: e.kg, at: e.day);
    final r = at(e.heightCm);
    // Adults do not grow: a corrected height applies to old entries too.
    return r.isChild ? r : at(p.heightCm);
  }

  void saveProfile(Profile p, {double? kg}) {
    profile = p;
    if (kg != null) _putWeight(DateTime.now(), kg);
    _changed();
  }

  void addWeight(DateTime day, double kg) {
    _putWeight(day, kg);
    _changed();
  }

  void _putWeight(DateTime at, double kg) {
    final day = dayOf(at);
    weights = [
      ...weights.where((w) => w.day != day),
      WeightEntry(day, kg, profile!.heightCm),
    ]..sort((a, b) => a.day.compareTo(b.day));
  }

  void removeWeight(WeightEntry e) {
    weights = weights.where((w) => w != e).toList();
    _changed();
  }

  void setGoal(double? kg) {
    profile = profile!.withGoal(kg);
    _changed();
  }

  // Medicines

  static String _doseKey(Medication m, int minutes) => '${m.id}@$minutes';

  List<Dose> dosesOn(DateTime day) => [
        for (final m in meds)
          if (m.isDue(day))
            for (final t in m.times) (med: m, minutes: t)
      ]..sort((a, b) => a.minutes.compareTo(b.minutes));

  bool isTaken(DateTime day, Dose d) =>
      taken[dayKey(day)]?.contains(_doseKey(d.med, d.minutes)) ?? false;

  /// Taken and planned doses of a day. Past days count per medicine, so that
  /// changing a time later does not turn old doses into missed ones.
  (int, int) progress(DateTime day) {
    final doses = dosesOn(day);
    if (day == dayOf(DateTime.now())) {
      return (doses.where((d) => isTaken(day, d)).length, doses.length);
    }
    final log = taken[dayKey(day)] ?? const <String>{};
    var done = 0;
    for (final m in meds.where((m) => m.isDue(day))) {
      final n = log.where((k) => k.startsWith('${m.id}@')).length;
      done += n < m.times.length ? n : m.times.length;
    }
    return (done, doses.length);
  }

  void toggleTaken(DateTime day, Dose d) {
    final log = taken.putIfAbsent(dayKey(day), () => {});
    final key = _doseKey(d.med, d.minutes);
    if (!log.remove(key)) log.add(key);
    _changed();
  }

  void saveMed(Medication m) {
    final i = meds.indexWhere((x) => x.id == m.id);
    meds = i < 0 ? [...meds, m] : ([...meds]..[i] = m);
    _changed();
  }

  void removeMed(Medication m) {
    meds = meds.where((x) => x.id != m.id).toList();
    for (final log in taken.values) {
      log.removeWhere((k) => k.startsWith('${m.id}@'));
    }
    taken.removeWhere((_, log) => log.isEmpty);
    _changed();
  }

  void setReminders(bool on) {
    reminders = on;
    _changed();
  }

  /// Hands the whole schedule to the system. A dose already taken today is
  /// not announced again before tomorrow.
  void _syncReminders() {
    final l = L10n(language ??
        L10n.resolve(WidgetsBinding.instance.platformDispatcher.locales)
            .languageCode);
    final today = dayOf(DateTime.now());
    final tomorrow = addDays(today, 1).millisecondsSinceEpoch;
    Native.syncReminders(l.reminders, [
      if (reminders)
        for (final m in meds)
          for (final t in m.times)
            {
              'id': _doseKey(m, t),
              'title': l.reminderTitle(m.name),
              'body': m.dose.isEmpty ? l.reminderBody : '${m.dose}. ${l.reminderBody}',
              'minutes': t,
              'days': m.weekdays.toList(),
              'notBefore': isTaken(today, (med: m, minutes: t)) ? tomorrow : 0,
            }
    ]).onError((e, _) => debugPrint('Reminders not scheduled: $e'));
  }

  // Settings

  void setLanguage(String? code) {
    language = code;
    _changed();
  }

  void setTheme(String t) {
    theme = t;
    _changed();
  }

  void wipe() {
    _reset();
    _changed();
    // Also clear the copy that load() may have set aside.
    _pending = _pending
        .then((_) => Native.write(_unreadable, ''))
        .onError((_, _) => saveFailed.value = true);
  }
}

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);
}

extension AppContext on BuildContext {
  AppStore get store =>
      dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
  L10n get l => L10n.of(this);
}
