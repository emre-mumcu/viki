import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../widgets/bmi_visuals.dart';
import '../widgets/common.dart';
import 'body_form.dart';
import 'measures_page.dart';
import 'meds_page.dart';
import 'people_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.openTab});
  final ValueChanged<int> openTab;

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    final p = context.store.person, profile = p.profile, r = p.bmi;
    return Scaffold(
      appBar: AppBar(title: const PersonTitle('Viki'), actions: [
        IconButton(
            tooltip: l.calculator,
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        const BodyFormPage(BodyFormMode.calculator)))),
      ]),
      body: PageList(children: [
        if (p.meds.isEmpty)
          Card(
            child: ListTile(
                leading: Icon(Icons.medication_outlined,
                    color: t.colorScheme.primary),
                title: Text(l.addMed),
                subtitle: Text(l.noMedsSub),
                onTap: () => openMed(context)),
          )
        else
          NextDoseCard(onTap: () => openTab(2)),
        for (final m in p.meds)
          if ((m.daysLeft ?? lowStockDays + 1) <= lowStockDays)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Card(
                child: ListTile(
                    leading: Icon(Icons.inventory_2_outlined,
                        color: t.colorScheme.error),
                    title: Text(m.name),
                    subtitle: Text(l.daysLeft(m.daysLeft!)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openMed(context, m)),
              ),
            ),
        const SizedBox(height: 12),
        if (profile == null)
          const ProfilePrompt()
        else if (r == null)
          Panel(
              onTap: () => addWeight(context),
              child: Row(children: [
                const Icon(Icons.add),
                const SizedBox(width: 12),
                Text(l.addWeight, style: t.textTheme.titleMedium),
              ]))
        else ...[
          Panel(
            onTap: () => _explain(context, r),
            child: Column(children: [
              Row(children: [
                Expanded(child: BmiGauge(r)),
                const SizedBox(width: 12),
                BodyFigure(
                    sex: profile.sex,
                    result: r,
                    height: 136,
                    goalBmi: profile.goalKg == null
                        ? null
                        : profile.goalKg! /
                            (profile.heightCm * profile.heightCm / 10000)),
              ]),
              const SizedBox(height: 12),
              Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    ZoneChip(r),
                    TextButton.icon(
                        onPressed: () => _explain(context, r),
                        icon: const Icon(Icons.help_outline, size: 20),
                        label: Text(l.whatNow)),
                  ]),
              Text(
                  [
                    l.mass(p.currentKg!),
                    l.bodyHeight(profile.heightCm),
                    l.years(r.ageYears)
                  ].join('  ·  '),
                  style: t.textTheme.bodyLarge),
            ]),
          ),
          const SizedBox(height: 12),
          TileGrid(_tiles(context, p, r)),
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
      ]),
    );
  }

  List<Widget> _tiles(BuildContext context, Person p, BmiResult r) {
    final l = context.l, cm = p.profile!.heightCm, kg = p.currentKg!;
    final lo = r.healthyKgMin(cm), hi = r.healthyKgMax(cm);
    final waist = p.latest(VitalKind.waist);
    final ratio = waist == null ? null : waist.a / cm;
    final risk = ratio == null ? '' : l.waistRisk(ratio);
    return [
      StatTile(
          icon: Icons.favorite_outline,
          label: l.healthyRange,
          value: '${l.num(l.toMass(lo))} - ${l.mass(hi)}'),
      StatTile(
          icon: Icons.compare_arrows,
          label: l.toHealthy,
          value: r.zone == BmiZone.normal
              ? l.inRange
              : kg < lo
                  ? '+${l.mass(lo - kg)}'
                  : '−${l.mass(kg - hi)}'),
      StatTile(
          icon: Icons.straighten,
          label: ratio == null ? l.addWaist : l.waistRatio,
          value: ratio == null
              ? '+ ${l.vital(VitalKind.waist)}'
              : '${l.num(ratio, 2)}${risk.isEmpty ? '' : ' · $risk'}',
          onTap: () => addVital(context, VitalKind.waist)),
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

void _explain(BuildContext context, BmiResult r) {
  final l = context.l, t = Theme.of(context);
  showSheet(
      context,
      SheetBody([
        Text('${l.bmi} ${l.num(r.bmi)}',
            style: t.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ZoneChip(r),
        const SizedBox(height: 16),
        Text(l.explain(r.zone, child: r.isChild), style: t.textTheme.bodyLarge),
        const SizedBox(height: 12),
        Text(l.bmiLimits, style: t.textTheme.bodyLarge),
        const SizedBox(height: 16),
        Text(l.disclaimer, style: t.textTheme.bodySmall),
      ]));
}
