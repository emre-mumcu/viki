import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/weight_chart.dart';

class WeightPage extends StatefulWidget {
  const WeightPage({super.key});
  @override
  State<WeightPage> createState() => _WeightPageState();
}

class _WeightPageState extends State<WeightPage> {
  /// Days shown in the chart; null shows everything.
  int? _range = 92;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, t = Theme.of(context);
    final from = _range == null ? null : addDays(dayOf(DateTime.now()), -_range!);
    final shown = [
      for (final w in s.weights)
        if (from == null || !w.day.isBefore(from)) w
    ];
    final bmi = s.bmi, cm = s.profile!.heightCm;
    return Scaffold(
      appBar: AppBar(title: Text(l.tabWeight)),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showWeightSheet(context),
          icon: const Icon(Icons.add),
          label: Text(l.addWeight)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          const _GoalCard(),
          const SizedBox(height: 12),
          Panel(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(spacing: 8, children: [
                    for (final (days, name) in [
                      (31, l.month1),
                      (92, l.month3),
                      (366, l.year1),
                      (null, l.all)
                    ])
                      ChoiceChip(
                          label: Text(name),
                          showCheckmark: false,
                          selected: _range == days,
                          onSelected: (_) => setState(() => _range = days)),
                  ]),
                  const SizedBox(height: 8),
                  if (shown.isEmpty || bmi == null)
                    SizedBox(
                        height: 220,
                        child: Center(child: Text(l.noWeightInRange)))
                  else
                    WeightChart(
                        entries: shown,
                        healthyMin: bmi.healthyKgMin(cm),
                        healthyMax: bmi.healthyKgMax(cm),
                        goal: s.profile!.goalKg),
                ]),
          ),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Stats(shown),
            const SizedBox(height: 20),
            Text(l.history, style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Column(children: [
                for (final w in shown.reversed)
                  ListTile(
                    title: Text(l.kg(w.kg),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(shortDate(context, w.day)),
                    trailing: _BmiBadge(w),
                    onTap: () => _showWeightSheet(context, w),
                  ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _BmiBadge extends StatelessWidget {
  const _BmiBadge(this.entry);
  final WeightEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l, r = context.store.bmiOf(entry);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(zoneIcon(r.zone),
          size: 18,
          color: zoneColor(r.zone),
          semanticLabel: l.zone(r.zone, child: r.isChild)),
      const SizedBox(width: 6),
      Text('${l.bmi} ${l.num(r.bmi)}',
          style: Theme.of(context).textTheme.bodyMedium),
    ]);
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.entries);
  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final kgs = entries.map((e) => e.kg);
    final diff = entries.last.kg - entries.first.kg;
    final sign = diff >= .05 ? '+' : diff <= -.05 ? '−' : '';
    return IntrinsicHeight(
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final (icon, label, value) in [
              (Icons.swap_vert, l.change, '$sign${l.kg(diff.abs())}'),
              (Icons.south, l.lowest, l.kg(kgs.reduce(math.min))),
              (Icons.north, l.highest, l.kg(kgs.reduce(math.max))),
            ])
              Expanded(child: StatTile(icon: icon, label: label, value: value)),
          ]),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard();

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, t = Theme.of(context);
    final now = s.currentKg, goal = s.profile!.goalKg;
    String? status;
    var progress = 0.0;
    if (now != null && goal != null) {
      final start = s.weights.first.kg;
      final reached = start >= goal ? now <= goal : now >= goal;
      status = reached ? l.goalReached : l.toGoal(l.kg((now - goal).abs()));
      progress =
          reached ? 1 : ((start - now) / (start - goal)).clamp(0.0, 1.0);
    }
    return Panel(
      onTap: () => _showGoalSheet(context),
      child: Row(children: [
        SizedBox.square(
          dimension: 96,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
                value: progress,
                strokeWidth: 10,
                strokeCap: StrokeCap.round,
                backgroundColor: t.colorScheme.surfaceContainerHighest),
            Center(
                child: goal == null
                    ? Icon(Icons.flag_outlined,
                        size: 34, color: t.colorScheme.primary)
                    : Text(l.percent(progress * 100),
                        style: t.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700))),
          ]),
        ),
        const SizedBox(width: 20),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(now == null ? '-' : l.kg(now),
                style: t.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text(goal == null ? l.setGoal : '${l.goal}: ${l.kg(goal)}',
                style: t.textTheme.titleSmall
                    ?.copyWith(color: t.colorScheme.primary)),
            if (status != null) Text(status),
          ]),
        ),
        const Icon(Icons.edit_outlined, size: 20),
      ]),
    );
  }
}

Future<void> _showWeightSheet(BuildContext context, [WeightEntry? entry]) =>
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _WeightSheet(entry));

class _WeightSheet extends StatefulWidget {
  const _WeightSheet(this.entry);
  final WeightEntry? entry;
  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  late DateTime _day = widget.entry?.day ?? dayOf(DateTime.now());
  double? _kg;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store;
    final kg = _kg ?? widget.entry?.kg ?? s.currentKg ?? 70;
    return _Sheet([
      ValueSlider(
          label: l.weight,
          value: kg,
          min: 10,
          max: 250,
          step: .1,
          digits: 1,
          unit: 'kg',
          onChanged: (v) => setState(() => _kg = v)),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.event),
        title: Text(l.date),
        trailing: Text(_day == dayOf(DateTime.now())
            ? l.today
            : shortDate(context, _day)),
        // An existing entry keeps its day.
        onTap: widget.entry != null
            ? null
            : () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                    context: context,
                    initialDate: _day,
                    firstDate: DateTime(s.profile!.birth.year + minAgeYears,
                        s.profile!.birth.month, s.profile!.birth.day),
                    lastDate: now);
                if (d != null && mounted) setState(() => _day = d);
              },
      ),
      const SizedBox(height: 12),
      Row(spacing: 12, children: [
        if (widget.entry != null)
          Expanded(
            child: TextButton.icon(
                onPressed: () {
                  s.removeWeight(widget.entry!);
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(l.delete)),
          ),
        Expanded(
          child: FilledButton(
              onPressed: () {
                s.addWeight(_day, kg);
                Navigator.pop(context);
              },
              child: Text(l.save)),
        ),
      ]),
    ]);
  }
}

Future<void> _showGoalSheet(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _GoalSheet());

class _GoalSheet extends StatefulWidget {
  const _GoalSheet();
  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  double? _kg;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, p = s.profile!, r = s.bmi;
    // Suggest the nearest healthy weight.
    final kg = _kg ??
        p.goalKg ??
        (r == null
            ? 65.0
            : double.parse(s.currentKg!
                .clamp(r.healthyKgMin(p.heightCm), r.healthyKgMax(p.heightCm) - .5)
                .toStringAsFixed(1)));
    return _Sheet([
      ValueSlider(
          label: l.goal,
          value: kg,
          min: 10,
          max: 250,
          step: .1,
          digits: 1,
          unit: 'kg',
          onChanged: (v) => setState(() => _kg = v)),
      if (r != null)
        Text(
            '${l.healthyRange}: ${l.num(r.healthyKgMin(p.heightCm))} - ${l.kg(r.healthyKgMax(p.heightCm))}'),
      const SizedBox(height: 16),
      Row(spacing: 12, children: [
        if (p.goalKg != null)
          Expanded(
            child: TextButton(
                onPressed: () {
                  s.setGoal(null);
                  Navigator.pop(context);
                },
                child: Text(l.remove)),
          ),
        Expanded(
          child: FilledButton(
              onPressed: () {
                s.setGoal(kg);
                Navigator.pop(context);
              },
              child: Text(l.save)),
        ),
      ]),
    ]);
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: children)),
      );
}
