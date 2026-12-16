import 'dart:math' as math;

import 'who_lms.dart';

enum Sex { male, female }

enum BmiZone { severeThin, thin, normal, overweight, obese1, obese2, obese3 }

/// One coloured stretch of the BMI scale.
typedef BmiSegment = ({BmiZone zone, double from, double to});

const int minAgeYears = 5;

/// The WHO 5-19 reference ends at 19 years 0 months.
const int _lastChildMonth = 228;

int ageInMonths(DateTime birth, DateTime at) {
  var months = (at.year - birth.year) * 12 + at.month - birth.month;
  if (at.day < birth.day) months--;
  return math.max(0, months);
}

class BmiResult {
  const BmiResult._({
    required this.bmi,
    required this.ageMonths,
    required this.segments,
    required this.healthyMin,
    required this.healthyMax,
    this.percentile,
    this.bodyFat,
    this.bmr,
  });

  final double bmi;
  final int ageMonths;
  final List<BmiSegment> segments;

  /// Healthy BMI limits for this age and sex.
  final double healthyMin, healthyMax;

  /// BMI-for-age percentile; children and teenagers only.
  final double? percentile;

  /// Estimated body fat in percent (Deurenberg 1991); adults only.
  final double? bodyFat;

  /// Resting energy in kcal/day (Mifflin-St Jeor); adults only.
  final double? bmr;

  int get ageYears => ageMonths ~/ 12;
  bool get isChild => ageMonths <= _lastChildMonth;
  bool get isSenior => ageYears >= 65;
  double get scaleMin => segments.first.from;
  double get scaleMax => segments.last.to;

  BmiZone get zone =>
      segments.lastWhere((s) => bmi >= s.from, orElse: () => segments.first).zone;

  double healthyKgMin(double heightCm) => healthyMin * _m2(heightCm);
  double healthyKgMax(double heightCm) => healthyMax * _m2(heightCm);

  static double _m2(double cm) => cm * cm / 10000;

  factory BmiResult.compute({
    required Sex sex,
    required DateTime birth,
    required double heightCm,
    required double weightKg,
    DateTime? at,
  }) {
    final months = ageInMonths(birth, at ?? DateTime.now());
    final bmi = weightKg / _m2(heightCm);
    return months <= _lastChildMonth
        ? BmiResult._child(sex, months, bmi)
        : BmiResult._adult(sex, months, bmi, heightCm, weightKg);
  }

  factory BmiResult._adult(
      Sex sex, int months, double bmi, double heightCm, double kg) {
    final years = months / 12;
    final male = sex == Sex.male;
    return BmiResult._(
      bmi: bmi,
      ageMonths: months,
      healthyMin: 18.5,
      healthyMax: 25,
      segments: const [
        (zone: BmiZone.severeThin, from: 12, to: 16),
        (zone: BmiZone.thin, from: 16, to: 18.5),
        (zone: BmiZone.normal, from: 18.5, to: 25),
        (zone: BmiZone.overweight, from: 25, to: 30),
        (zone: BmiZone.obese1, from: 30, to: 35),
        (zone: BmiZone.obese2, from: 35, to: 40),
        (zone: BmiZone.obese3, from: 40, to: 46),
      ],
      bodyFat: (1.2 * bmi + 0.23 * years - (male ? 10.8 : 0) - 5.4).clamp(2, 70),
      bmr: 10 * kg + 6.25 * heightCm - 5 * years + (male ? 5 : -161),
    );
  }

  /// Zones sit at -3, -2, +1 and +2 SD of the WHO reference.
  factory BmiResult._child(Sex sex, int months, double bmi) {
    final table = sex == Sex.male ? whoBoys : whoGirls;
    final (l, m, s) =
        table[(months - whoFirstMonth).clamp(0, table.length - 1)];
    double at(double z) => m * math.pow(1 + l * s * z, 1 / l);
    final z = (math.pow(bmi / m, l) - 1) / (l * s);
    final sd3 = at(-3), sd2 = at(-2), over = at(1), obese = at(2);
    return BmiResult._(
      bmi: bmi,
      ageMonths: months,
      healthyMin: sd2,
      healthyMax: over,
      percentile: (_normalCdf(z) * 100).clamp(0.1, 99.9),
      segments: [
        (zone: BmiZone.severeThin, from: sd3 - 2, to: sd3),
        (zone: BmiZone.thin, from: sd3, to: sd2),
        (zone: BmiZone.normal, from: sd2, to: over),
        (zone: BmiZone.overweight, from: over, to: obese),
        (zone: BmiZone.obese1, from: obese, to: obese + 7),
      ],
    );
  }

  /// Abramowitz-Stegun 26.2.17.
  static double _normalCdf(double z) {
    final t = 1 / (1 + 0.2316419 * z.abs());
    final tail = math.exp(-z * z / 2) /
        math.sqrt(2 * math.pi) *
        t *
        (0.319381530 +
            t * (-0.356563782 +
                t * (1.781477937 + t * (-1.821255978 + t * 1.330274429))));
    return z >= 0 ? 1 - tail : tail;
  }
}
