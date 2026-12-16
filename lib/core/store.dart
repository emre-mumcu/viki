import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'bmi.dart';
import 'l10n.dart';
import 'models.dart';
import 'native.dart';

/// App state, kept in memory and saved as one JSON file on the device.
class AppStore extends ChangeNotifier {
  static const _file = 'viki.json';

  Profile? profile;

  /// Ascending by day.
  List<WeightEntry> weights = [];
  List<Medication> meds = [];

  /// Taken doses per day as `medicationId@minutes`.
  Map<String, Set<String>> taken = {};

  /// `null` follows the device.
  String? language;
  String theme = 'system';

  /// True while the last save failed; the shell reports it.
  final saveFailed = ValueNotifier(false);
  Future<void> _pending = Future.value();

  Future<void> load() async {
    final raw = await Native.read(_file);
    if (raw == null || raw.isEmpty) return;
    try {
      _fromJson(jsonDecode(raw));
    } catch (e) {
      debugPrint('Unreadable data file: $e');
      // Keep the unreadable file aside instead of overwriting it.
      await Native.write('viki-unreadable.json', raw);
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
