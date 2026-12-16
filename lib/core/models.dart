import 'bmi.dart';

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar arithmetic that stays correct across daylight saving changes.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

typedef Json = Map<String, dynamic>;

class Profile {
  const Profile(
      {required this.sex,
      required this.birth,
      required this.heightCm,
      this.goalKg});
  final Sex sex;
  final DateTime birth;
  final double heightCm;
  final double? goalKg;

  Profile withGoal(double? kg) =>
      Profile(sex: sex, birth: birth, heightCm: heightCm, goalKg: kg);

  Json toJson() => {
        'sex': sex.name,
        'birth': dayKey(birth),
        'height': heightCm,
        'goal': goalKg,
      };
  factory Profile.fromJson(Json j) => Profile(
      sex: Sex.values.byName(j['sex']),
      birth: DateTime.parse(j['birth']),
      heightCm: (j['height'] as num).toDouble(),
      goalKg: (j['goal'] as num?)?.toDouble());
}

/// One weight per day. Height is kept because children grow between entries.
class WeightEntry {
  const WeightEntry(this.day, this.kg, this.heightCm);
  final DateTime day;
  final double kg, heightCm;

  Json toJson() => {'day': dayKey(day), 'kg': kg, 'height': heightCm};
  factory WeightEntry.fromJson(Json j) => WeightEntry(DateTime.parse(j['day']),
      (j['kg'] as num).toDouble(), (j['height'] as num).toDouble());
}

enum MedForm { pill, syrup, injection, drops, other }

class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dose,
    required this.form,
    required this.color,
    required this.times,
    required this.weekdays,
    required this.since,
  });
  final String id, name, dose;
  final MedForm form;

  /// Index into the medicine palette.
  final int color;

  /// Minutes after midnight, ascending.
  final List<int> times;

  /// 1 (Monday) to 7 (Sunday).
  final Set<int> weekdays;
  final DateTime since;

  bool isDue(DateTime day) =>
      !day.isBefore(since) && weekdays.contains(day.weekday);

  Json toJson() => {
        'id': id,
        'name': name,
        'dose': dose,
        'form': form.name,
        'color': color,
        'times': times,
        'weekdays': weekdays.toList(),
        'since': dayKey(since),
      };
  factory Medication.fromJson(Json j) => Medication(
      id: j['id'],
      name: j['name'],
      dose: j['dose'],
      form: MedForm.values.byName(j['form']),
      color: j['color'],
      times: List<int>.from(j['times']),
      weekdays: Set<int>.from(j['weekdays']),
      since: DateTime.parse(j['since']));
}
