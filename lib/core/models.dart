import 'bmi.dart';

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar arithmetic that stays correct across daylight saving changes.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Days since 1970-01-01, independent of the time zone.
int epochDay(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

typedef Json = Map<String, dynamic>;

DateTime? _date(Object? s) => s == null ? null : DateTime.parse(s as String);
double? _double(Object? n) => (n as num?)?.toDouble();

String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

class Profile {
  const Profile(
      {required this.sex,
      required this.birth,
      required this.heightCm,
      this.goalKg,
      this.goalStartKg});
  final Sex sex;
  final DateTime birth;
  final double heightCm;
  final double? goalKg;

  /// Weight when the goal was set; progress counts from here.
  final double? goalStartKg;

  Profile withGoal(double? kg, double? startKg) => Profile(
      sex: sex,
      birth: birth,
      heightCm: heightCm,
      goalKg: kg,
      goalStartKg: kg == null ? null : startKg);

  Json toJson() => {
        'sex': sex.name,
        'birth': dayKey(birth),
        'height': heightCm,
        'goal': goalKg,
        'goalStart': goalStartKg,
      };
  factory Profile.fromJson(Json j) => Profile(
      sex: Sex.values.byName(j['sex']),
      birth: DateTime.parse(j['birth']),
      heightCm: _double(j['height'])!,
      goalKg: _double(j['goal']),
      goalStartKg: _double(j['goalStart']));
}

/// One weight per day. Height is kept because children grow between entries.
class WeightEntry {
  const WeightEntry(this.day, this.kg, this.heightCm);
  final DateTime day;
  final double kg, heightCm;

  Json toJson() => {'day': dayKey(day), 'kg': kg, 'height': heightCm};
  factory WeightEntry.fromJson(Json j) => WeightEntry(
      DateTime.parse(j['day']), _double(j['kg'])!, _double(j['height'])!);
}

enum VitalKind { waist, pressure, glucose }

/// A measurement besides weight. [a] is the waist in cm, the systolic pressure
/// in mmHg or the glucose in mg/dL; [b] the diastolic pressure; [c] the pulse.
class Vital {
  const Vital(this.kind, this.at, this.a, [this.b, this.c]);
  final VitalKind kind;
  final DateTime at;
  final double a;
  final double? b, c;

  Json toJson() => {
        'kind': kind.name,
        'at': at.toIso8601String(),
        'a': a,
        if (b != null) 'b': b,
        if (c != null) 'c': c,
      };
  factory Vital.fromJson(Json j) => Vital(
      VitalKind.values.byName(j['kind']),
      DateTime.parse(j['at']),
      _double(j['a'])!,
      _double(j['b']),
      _double(j['c']));
}

enum MedForm { pill, syrup, injection, drops, other }

enum PlanKind { weekly, interval, asNeeded }

/// How a medicine is taken from [from] on, until the next plan starts.
class MedPlan {
  const MedPlan({
    required this.kind,
    required this.from,
    this.times = const [],
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.every = 2,
    DateTime? anchor,
    this.paused = false,
  }) : anchor = anchor ?? from;
  final PlanKind kind;
  final DateTime from;

  /// Minutes after midnight, ascending.
  final List<int> times;

  /// 1 (Monday) to 7 (Sunday); used by [PlanKind.weekly].
  final Set<int> weekdays;

  /// Every n-th day counted from [anchor]; used by [PlanKind.interval].
  final int every;
  final DateTime anchor;
  final bool paused;

  bool get hasTimes => !paused && kind != PlanKind.asNeeded;

  bool isDue(DateTime day) => !paused && switch (kind) {
        PlanKind.weekly => weekdays.contains(day.weekday),
        PlanKind.interval => (epochDay(day) - epochDay(anchor)) % every == 0,
        PlanKind.asNeeded => false,
      };

  /// Average number of planned doses per day.
  double get dosesPerDay => !hasTimes
      ? 0
      : kind == PlanKind.interval
          ? times.length / every
          : times.length * weekdays.length / 7;

  MedPlan startingOn(DateTime day, {required bool paused}) => MedPlan(
      kind: kind,
      paused: paused,
      from: day,
      times: times,
      weekdays: weekdays,
      every: every,
      anchor: anchor);

  Json toJson() => {
        'kind': kind.name,
        'from': dayKey(from),
        'times': times,
        'weekdays': weekdays.toList(),
        'every': every,
        'anchor': dayKey(anchor),
        'paused': paused,
      };
  factory MedPlan.fromJson(Json j) => MedPlan(
      kind: PlanKind.values.byName(j['kind']),
      from: DateTime.parse(j['from']),
      times: List<int>.from(j['times']),
      weekdays: Set<int>.from(j['weekdays']),
      every: (j['every'] as int).clamp(1, 365),
      anchor: _date(j['anchor']),
      paused: j['paused'] ?? false);
}

class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dose,
    required this.form,
    required this.color,
    required this.plans,
    this.until,
    this.stock,
    this.perDose = 1,
  });
  final String id, name, dose;
  final MedForm form;

  /// Index into the medicine palette.
  final int color;

  /// Ascending by start day. Earlier plans stay, so that a change never
  /// rewrites the past.
  final List<MedPlan> plans;

  /// Last day of the treatment, if it ends.
  final DateTime? until;

  /// Units left; null when not tracked.
  final double? stock;

  /// Units used per dose.
  final double perDose;

  MedPlan get plan => plans.last;

  MedPlan? planOn(DateTime day) {
    if (until != null && day.isAfter(until!)) return null;
    for (final p in plans.reversed) {
      if (!day.isBefore(p.from)) return p;
    }
    return null;
  }

  bool isDue(DateTime day) => planOn(day)?.isDue(day) ?? false;
  List<int> timesOn(DateTime day) =>
      isDue(day) ? planOn(day)!.times : const [];

  /// Whole days the stock lasts; null if unknown.
  int? get daysLeft {
    final perDay = plan.dosesPerDay * perDose;
    return stock == null || perDay <= 0 ? null : (stock! / perDay).floor();
  }

  /// Replaces the plan from its start day on.
  Medication withPlan(MedPlan p) => copyWith(plans: [
        for (final old in plans)
          if (old.from.isBefore(p.from)) old,
        p,
      ]);

  /// Pauses or continues from [today] on; earlier days stay as they were.
  Medication pause(bool paused, DateTime today) =>
      withPlan(plan.startingOn(today, paused: paused));

  Medication copyWith({List<MedPlan>? plans, double? stock}) => Medication(
      id: id,
      name: name,
      dose: dose,
      form: form,
      color: color,
      plans: plans ?? this.plans,
      until: until,
      stock: stock ?? this.stock,
      perDose: perDose);

  Json toJson() => {
        'id': id,
        'name': name,
        'dose': dose,
        'form': form.name,
        'color': color,
        'plans': plans,
        'until': until == null ? null : dayKey(until!),
        'stock': stock,
        'perDose': perDose,
      };
  factory Medication.fromJson(Json j) => Medication(
      id: j['id'],
      name: j['name'],
      dose: j['dose'],
      form: MedForm.values.byName(j['form']),
      color: j['color'],
      plans: j['plans'] == null
          // Version 1 had a single weekly plan.
          ? [
              MedPlan(
                  kind: PlanKind.weekly,
                  from: DateTime.parse(j['since']),
                  times: List<int>.from(j['times']),
                  weekdays: Set<int>.from(j['weekdays']))
            ]
          : [for (final p in j['plans'] as List) MedPlan.fromJson(p)],
      until: _date(j['until']),
      stock: _double(j['stock']),
      perDose: _double(j['perDose']) ?? 1);
}

/// One planned intake.
typedef Dose = ({Medication med, int minutes});

/// Everything recorded for one member of the family.
class Person {
  Person({required this.id, this.name = '', this.profile});
  final String id;
  String name;

  /// Null while only medicines are tracked.
  Profile? profile;

  /// Ascending by day.
  List<WeightEntry> weights = [];

  /// Ascending by time.
  List<Vital> vitals = [];
  List<Medication> meds = [];

  /// Per day `medicationId@minutes` and when it was taken, in milliseconds
  /// since the epoch; 0 if unknown.
  Map<String, Map<String, int>> log = {};

  Json toJson() => {
        'id': id,
        'name': name,
        'profile': profile,
        'weights': weights,
        'vitals': vitals,
        'meds': meds,
        'log': log,
      };

  factory Person.fromJson(Json j) => Person(
      id: j['id'],
      name: j['name'],
      profile: j['profile'] == null ? null : Profile.fromJson(j['profile']))
    ..weights = [for (final w in j['weights'] as List) WeightEntry.fromJson(w)]
    ..vitals = [for (final v in j['vitals'] as List) Vital.fromJson(v)]
    ..meds = [for (final m in j['meds'] as List) Medication.fromJson(m)]
    ..log = {
      for (final e in (j['log'] as Json).entries)
        e.key: Map<String, int>.from(e.value)
    };

  /// Version 1 stored one person directly in the file.
  factory Person.fromV1(Json j) {
    final weights = [
      for (final w in j['weights'] as List) WeightEntry.fromJson(w)
    ];
    var profile =
        j['profile'] == null ? null : Profile.fromJson(j['profile'] as Json);
    if (profile?.goalKg != null) {
      profile = profile!.withGoal(profile.goalKg, weights.firstOrNull?.kg);
    }
    return Person(id: newId(), profile: profile)
      ..weights = weights
      ..meds = [for (final m in j['meds'] as List) Medication.fromJson(m)]
      ..log = {
        for (final e in (j['taken'] as Json).entries)
          e.key: {for (final k in e.value as List) k as String: 0}
      };
  }

  // Weight and BMI

  double? get currentKg => weights.lastOrNull?.kg;

  BmiResult? get bmi => profile == null || weights.isEmpty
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

  void putWeight(DateTime at, double kg) {
    final day = dayOf(at);
    final old = weights.where((w) => w.day == day).firstOrNull;
    // Correcting an old entry keeps the height of that time.
    final height = old == null || day == dayOf(DateTime.now())
        ? profile!.heightCm
        : old.heightCm;
    restoreWeight(WeightEntry(day, kg, height));
  }

  void restoreWeight(WeightEntry e) => weights = [
        ...weights.where((w) => w.day != e.day),
        e,
      ]..sort((a, b) => a.day.compareTo(b.day));

  void setGoal(double? kg) {
    final p = profile!;
    final same = kg != null && kg == p.goalKg;
    profile = p.withGoal(kg, same ? p.goalStartKg : currentKg);
  }

  /// 0 to 1 towards the goal, 1 once it is reached; null without a goal.
  double? get goalProgress {
    final now = currentKg, goal = profile?.goalKg;
    if (now == null || goal == null) return null;
    final start = profile!.goalStartKg ?? weights.first.kg;
    if (start >= goal ? now <= goal : now >= goal) return 1;
    return start == goal
        ? 0
        : ((start - now) / (start - goal)).clamp(0.0, 1.0);
  }

  void putVital(Vital v) =>
      vitals = [...vitals, v]..sort((a, b) => a.at.compareTo(b.at));
  void removeVital(Vital v) =>
      vitals = vitals.where((x) => !identical(x, v)).toList();
  Vital? latest(VitalKind k) => vitals.where((v) => v.kind == k).lastOrNull;

  // Medicines

  static String doseKey(Medication m, int minutes) => '${m.id}@$minutes';

  List<Dose> dosesOn(DateTime day) => [
        for (final m in meds)
          for (final t in m.timesOn(day)) (med: m, minutes: t)
      ]..sort((a, b) => a.minutes.compareTo(b.minutes));

  /// When the dose was taken: null if not taken, 0 if the time is unknown.
  int? takenAt(DateTime day, Dose d) =>
      log[dayKey(day)]?[doseKey(d.med, d.minutes)];
  bool isTaken(DateTime day, Dose d) => takenAt(day, d) != null;

  /// Doses of an as-needed medicine on a day, as minutes after midnight.
  List<int> takenAsNeeded(DateTime day, Medication m) => [
        for (final k in log[dayKey(day)]?.keys ?? const <String>[])
          if (k.startsWith('${m.id}@')) int.parse(k.split('@').last)
      ]..sort();

  /// Taken and planned doses of a day.
  (int, int) progress(DateTime day) {
    final done = log[dayKey(day)] ?? const <String, int>{};
    var taken = 0, total = 0;
    for (final m in meds) {
      final planned = m.timesOn(day).length;
      final n = done.keys.where((k) => k.startsWith('${m.id}@')).length;
      taken += n < planned ? n : planned;
      total += planned;
    }
    return (taken, total);
  }

  /// The first open dose of today, even if late, else the next planned one.
  (DateTime, Dose)? nextDose(DateTime now) {
    for (var i = 0; i <= 31; i++) {
      final day = addDays(dayOf(now), i);
      for (final d in dosesOn(day)) {
        if (!isTaken(day, d)) return (day, d);
      }
    }
    return null;
  }

  /// Marks or unmarks a dose and adjusts the stock. Returns false if nothing
  /// changed.
  bool setTaken(DateTime day, String key, int? at) {
    final done = log.putIfAbsent(dayKey(day), () => {});
    if (done.containsKey(key) == (at != null)) return false;
    at == null ? done.remove(key) : done[key] = at;
    if (done.isEmpty) log.remove(dayKey(day));
    final i = meds.indexWhere((m) => key.startsWith('${m.id}@'));
    if (i >= 0 && meds[i].stock != null) {
      final m = meds[i];
      final left = m.stock! + (at == null ? m.perDose : -m.perDose);
      meds = [...meds]..[i] = m.copyWith(stock: left < 0 ? 0 : left);
    }
    return true;
  }

  void saveMed(Medication m, DateTime today) {
    final i = meds.indexWhere((x) => x.id == m.id);
    if (i < 0) {
      meds = [...meds, m];
      return;
    }
    meds = [...meds]..[i] = m;
    // Doses already taken today follow a changed time.
    final done = log[dayKey(today)], times = m.timesOn(today);
    if (done == null || times.isEmpty) return;
    for (final t in takenAsNeeded(today, m)) {
      if (times.contains(t)) continue;
      final free = times.where((x) => !done.containsKey(doseKey(m, x))).toList()
        ..sort((a, b) => (a - t).abs().compareTo((b - t).abs()));
      if (free.isEmpty) break;
      done[doseKey(m, free.first)] = done.remove(doseKey(m, t))!;
    }
  }

  void removeMed(Medication m) {
    meds = meds.where((x) => x.id != m.id).toList();
    for (final done in log.values) {
      done.removeWhere((k, _) => k.startsWith('${m.id}@'));
    }
    log.removeWhere((_, done) => done.isEmpty);
  }
}
