import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:viki/core/bmi.dart';
import 'package:viki/core/models.dart';

void main() {
  final today = DateTime(2026, 12, 20);
  Medication med(MedPlan plan, {double? stock}) => Medication(
      id: 'a',
      name: 'A',
      dose: '',
      form: MedForm.pill,
      color: 0,
      plans: [plan],
      stock: stock);

  test('version 1 data is taken over and survives saving', () {
    final old = Person.fromV1({
      'profile': {
        'sex': 'male',
        'birth': '1990-01-01',
        'height': 180,
        'goal': 75,
      },
      'weights': [
        {'day': '2026-11-01', 'kg': 90, 'height': 180},
        {'day': '2026-12-01', 'kg': 85, 'height': 180},
      ],
      'meds': [
        {
          'id': 'a',
          'name': 'A',
          'dose': '',
          'form': 'pill',
          'color': 1,
          'times': [480],
          'weekdays': [1, 2, 3, 4, 5, 6, 7],
          'since': '2026-12-01',
        }
      ],
      'taken': {
        '2026-12-19': ['a@480']
      },
    });
    for (final p in [old, Person.fromJson(jsonDecode(jsonEncode(old)))]) {
      expect(p.goalProgress, closeTo(1 / 3, 1e-9));
      expect(p.progress(DateTime(2026, 12, 19)), (1, 1));
      expect(p.progress(DateTime(2026, 11, 30)), (0, 0));
    }
  });

  test('a goal counts from the weight at which it was set', () {
    final p = Person(
        id: 'p',
        profile:
            Profile(sex: Sex.male, birth: DateTime(1990), heightCm: 180))
      ..weights = [
        WeightEntry(DateTime(2026, 1, 1), 90, 180),
        WeightEntry(DateTime(2026, 6, 1), 70, 180),
      ]
      ..setGoal(75);
    expect(p.goalProgress, 0);
    p.restoreWeight(WeightEntry(DateTime(2026, 7, 1), 75, 180));
    expect(p.goalProgress, 1);
  });

  test('changing or pausing a medicine leaves the past alone', () {
    final p = Person(id: 'p')
      ..meds = [
        med(MedPlan(
            kind: PlanKind.weekly,
            from: DateTime(2026, 12, 1),
            times: const [480]))
      ]
      ..log = {
        '2026-12-19': {'a@480': 0},
        '2026-12-20': {'a@480': 5},
      };
    p.saveMed(
        p.meds.single.withPlan(MedPlan(
            kind: PlanKind.weekly, from: today, times: const [540, 1200])),
        today);
    expect(p.progress(DateTime(2026, 12, 19)), (1, 1));
    // The dose already taken today moves to the nearest new time.
    expect(p.log['2026-12-20'], {'a@540': 5});
    p.saveMed(p.meds.single.pause(true, DateTime(2026, 12, 21)), today);
    expect(p.progress(DateTime(2026, 12, 21)), (0, 0));
    expect(p.progress(today), (1, 2));
  });

  test('interval and stock', () {
    final p = Person(id: 'p')
      ..meds = [
        med(
            MedPlan(
                kind: PlanKind.interval,
                every: 3,
                from: today,
                times: const [480]),
            stock: 2)
      ];
    expect([
      for (var i = 0; i < 7; i++) p.meds.single.isDue(addDays(today, i))
    ], [true, false, false, true, false, false, true]);
    expect(p.meds.single.daysLeft, 6);
    expect(p.setTaken(today, 'a@480', 1), isTrue);
    expect(p.setTaken(today, 'a@480', 2), isFalse);
    expect(p.meds.single.stock, 1);
    p.setTaken(today, 'a@480', null);
    expect(p.meds.single.stock, 2);
  });
}
