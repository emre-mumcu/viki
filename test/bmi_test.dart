import 'package:flutter_test/flutter_test.dart';
import 'package:viki/core/bmi.dart';

void main() {
  final now = DateTime(2026, 6, 15);
  BmiResult calc(Sex sex, int years, double cm, double kg) => BmiResult.compute(
      sex: sex,
      birth: DateTime(now.year - years, 6, 15),
      heightCm: cm,
      weightKg: kg,
      at: now);

  test('adult uses fixed WHO classes', () {
    final r = calc(Sex.male, 40, 180, 81);
    expect(r.bmi, closeTo(25, 1e-9));
    expect(r.zone, BmiZone.overweight);
    expect(r.percentile, isNull);
    expect(calc(Sex.female, 40, 180, 80).zone, BmiZone.normal);
  });

  test('child zones match the published WHO tables at age 10', () {
    // WHO 2007 BMI-for-age, 10y0m: boys -2SD 13.7, +1SD 18.5, +2SD 21.4;
    // girls -2SD 13.5, +1SD 19.0, +2SD 22.6.
    final b = calc(Sex.male, 10, 140, 35), g = calc(Sex.female, 10, 140, 35);
    expect(b.healthyMin, closeTo(13.7, .06));
    expect(b.healthyMax, closeTo(18.5, .06));
    expect(b.segments.last.from, closeTo(21.4, .06));
    expect(g.healthyMin, closeTo(13.5, .06));
    expect(g.healthyMax, closeTo(19.0, .06));
    expect(g.segments.last.from, closeTo(22.6, .06));
  });

  test('same BMI is judged by sex and age', () {
    const cm = 140.0, kg = 18.7 * 1.96;
    expect(calc(Sex.male, 10, cm, kg).zone, BmiZone.overweight);
    expect(calc(Sex.female, 10, cm, kg).zone, BmiZone.normal);
    expect(calc(Sex.male, 30, cm, kg).zone, BmiZone.normal);
  });
}
