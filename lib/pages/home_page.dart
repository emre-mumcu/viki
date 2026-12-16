import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../widgets/bmi_visuals.dart';
import '../widgets/common.dart';
import 'body_form.dart';
import 'meds_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.openTab});
  final ValueChanged<int> openTab;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, t = Theme.of(context);
    final p = s.profile!, r = s.bmi;
    return Scaffold(
      appBar: AppBar(title: const Text('Viki'), actions: [
        IconButton(
            tooltip: l.calculator,
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        const BodyFormPage(BodyFormMode.calculator)))),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (r == null)
            Panel(
                onTap: () => openTab(1),
                child: Row(children: [
                  const Icon(Icons.add),
                  const SizedBox(width: 12),
                  Text(l.addWeight, style: t.textTheme.titleMedium),
                ]))
          else ...[
            Panel(
              child: Column(children: [
                BmiGauge(r),
                const SizedBox(height: 14),
                Row(children: [
                  BodyFigure(
                      sex: p.sex,
                      result: r,
                      goalBmi: p.goalKg == null
                          ? null
                          : p.goalKg! / (p.heightCm * p.heightCm / 10000)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          ZoneChip(r),
                          _Fact(Icons.monitor_weight_outlined, l.weight,
                              l.kg(s.currentKg!)),
                          _Fact(Icons.height, l.height,
                              '${l.num(p.heightCm, 0)} cm'),
                          _Fact(Icons.cake_outlined, l.age, '${r.ageYears}'),
                        ]),
                  ),
                ]),
              ]),
            ),
            if (s.meds.isNotEmpty) ...[
              const SizedBox(height: 12),
              TodayCard(day: dayOf(DateTime.now()), onTap: () => openTab(2)),
            ],
            const SizedBox(height: 12),
            TileGrid(_tiles(context, r, p.heightCm, s.currentKg!)),
            const SizedBox(height: 16),
            Text(
                r.isChild
                    ? l.childNote
                    : r.isSenior
                        ? '${l.adultNote}\n${l.seniorNote}'
                        : l.adultNote,
                textAlign: TextAlign.center,
                style: t.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  List<Widget> _tiles(BuildContext context, BmiResult r, double cm, double kg) {
    final l = context.l;
    final lo = r.healthyKgMin(cm), hi = r.healthyKgMax(cm);
    final healthy = r.zone == BmiZone.normal;
    return [
      StatTile(
          icon: Icons.favorite_outline,
          label: l.healthyRange,
          value: '${l.num(lo)} - ${l.kg(hi)}'),
      StatTile(
          icon: Icons.straighten,
          label: l.toHealthy,
          value: healthy
              ? l.inRange
              : kg < lo
                  ? '+${l.kg(lo - kg)}'
                  : '−${l.kg(kg - hi)}'),
      if (r.percentile != null)
        StatTile(
            icon: Icons.child_care,
            label: l.percentile,
            value: l.num(r.percentile!)),
      if (r.bodyFat != null)
        StatTile(
            icon: Icons.water_drop_outlined,
            label: l.bodyFat,
            value: '≈ ${l.percent(r.bodyFat!)}'),
      if (r.bmr != null)
        StatTile(
            icon: Icons.local_fire_department_outlined,
            label: l.bmr,
            value: '≈ ${l.num(r.bmr!, 0)} ${l.perDay}'),
    ];
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Row(children: [
      Icon(icon, size: 20, color: t.colorScheme.onSurfaceVariant),
      const SizedBox(width: 10),
      Expanded(child: Text(label)),
      Text(value,
          style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
    ]);
  }
}
