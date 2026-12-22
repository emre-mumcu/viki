import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/trend_chart.dart';
import 'body_form.dart';
import 'people_page.dart';

/// Weight and the other measurements, one at a time.
class MeasuresPage extends StatefulWidget {
  const MeasuresPage({super.key});
  @override
  State<MeasuresPage> createState() => _MeasuresPageState();
}

class _MeasuresPageState extends State<MeasuresPage> {
  /// Null shows the weight.
  VitalKind? _kind;

  /// Days shown in the chart; null shows everything.
  int? _range = 92;

  @override
  Widget build(BuildContext context) {
    final l = context.l, p = context.store.person, kind = _kind;
    final from =
        _range == null ? null : addDays(dayOf(DateTime.now()), -_range!);
    bool shown(DateTime at) => from == null || !at.isBefore(from);
    return Scaffold(
      appBar: AppBar(title: PersonTitle(l.tabWeight), actions: [
        AddAction(l.add,
            onPressed: kind != null
                ? () => addVital(context, kind)
                : p.profile == null
                    ? null
                    : () => addWeight(context)),
      ]),
      body: PageList(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(spacing: 8, children: [
            for (final k in const [
              VitalKind.pressure,
              VitalKind.glucose,
              null,
              VitalKind.waist
            ])
              ChoiceChip(
                  avatar: Icon(vitalIcon(k)),
                  label: Text(k == null ? l.weight : l.vital(k)),
                  showCheckmark: false,
                  selected: kind == k,
                  onSelected: (_) => setState(() => _kind = k)),
          ]),
        ),
        const SizedBox(height: 12),
        if (kind != null)
          ..._vitals(
              kind, [for (final v in p.vitals) if (v.kind == kind && shown(v.at)) v])
        else if (p.profile == null)
          const ProfilePrompt()
        else
          ..._weights(p, [for (final w in p.weights) if (shown(w.day)) w]),
      ]),
    );
  }

  Widget _chart(Widget? chart) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 8, children: [
            for (final (days, name) in [
              (31, context.l.month1),
              (92, context.l.month3),
              (366, context.l.year1),
              (null, context.l.all)
            ])
              ChoiceChip(
                  label: Text(name),
                  showCheckmark: false,
                  selected: _range == days,
                  onSelected: (_) => setState(() => _range = days)),
          ]),
          const SizedBox(height: 8),
          chart ??
              SizedBox(
                  height: 160,
                  child: Center(child: Text(context.l.noWeightInRange))),
        ]),
      );

  List<Widget> _history(List<Widget> rows) => [
        const SizedBox(height: 20),
        Text(context.l.history, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(child: Column(children: rows)),
      ];

  List<Widget> _weights(Person p, List<WeightEntry> shown) {
    final l = context.l, bmi = p.bmi, cm = p.profile!.heightCm;
    final goal = p.profile!.goalKg;
    return [
      const _GoalCard(),
      const SizedBox(height: 12),
      _chart(shown.isEmpty || bmi == null
          ? null
          : TrendChart(
              points: [
                for (final w in shown) (at: w.day, values: [l.toMass(w.kg)])
              ],
              describe: (i) => l.mass(shown[i].kg),
              band: (
                l.toMass(bmi.healthyKgMin(cm)),
                l.toMass(bmi.healthyKgMax(cm))
              ),
              goal: goal == null ? null : l.toMass(goal),
              goalLabel: goal == null ? '' : '${l.goal}: ${l.mass(goal)}')),
      if (shown.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Stats([for (final w in shown) l.toMass(w.kg)], l, l.massUnit),
        ..._history([
          for (final w in shown.reversed)
            ListTile(
              title: Text(l.mass(w.kg),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(shortDate(context, w.day)),
              trailing: _BmiBadge(w),
              onTap: () => addWeight(context, w),
            ),
        ]),
      ],
    ];
  }

  List<Widget> _vitals(VitalKind kind, List<Vital> shown) {
    final l = context.l, t = Theme.of(context);
    List<double> values(Vital v) => switch (kind) {
          VitalKind.waist => [l.toLength(v.a)],
          VitalKind.pressure => [v.a, v.b ?? v.a],
          VitalKind.glucose => [l.toGlucose(v.a)],
        };
    final latest = context.store.person.latest(kind);
    final height = context.store.person.profile?.heightCm;
    double mean(int i) =>
        shown.map((v) => values(v)[i]).reduce((a, b) => a + b) / shown.length;
    final digits = kind == VitalKind.glucose && !l.mmol ? 0 : 1;
    return [
      Panel(
        onTap: () => addVital(context, kind),
        child: Row(children: [
          Icon(vitalIcon(kind), size: 40, color: t.colorScheme.primary),
          const SizedBox(width: 20),
          Expanded(
            child: latest == null
                ? Text(l.noVitals, style: t.textTheme.titleMedium)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text('${l.latest} · ${shortDate(context, latest.at)}',
                            style: t.textTheme.labelLarge),
                        Text(l.vitalValue(latest),
                            style: t.textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        if (latest.c != null)
                          Text('${l.pulse}: ${l.num(latest.c!, 0)}'),
                        if (kind == VitalKind.waist && height != null)
                          Text(ratioText(l, latest.a / height)),
                      ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      _chart(shown.isEmpty
          ? null
          : TrendChart(
              points: [for (final v in shown) (at: v.at, values: values(v))],
              describe: (i) => l.vitalValue(shown[i]),
              names: kind == VitalKind.pressure
                  ? [l.systolic, l.diastolic]
                  : const [])),
      if (shown.length > 1) ...[
        const SizedBox(height: 12),
        if (kind == VitalKind.pressure)
          StatTile(
              icon: Icons.functions,
              label: l.average,
              value: '${l.num(mean(0), 0)}/${l.num(mean(1), 0)} mmHg')
        else
          _Stats([for (final v in shown) values(v).first], l,
              kind == VitalKind.waist ? l.lengthUnit : l.glucoseUnit,
              digits: digits, average: kind == VitalKind.glucose),
      ],
      const SizedBox(height: 12),
      Panel(child: Text(l.vitalNote(kind), style: t.textTheme.bodyMedium)),
      if (shown.isNotEmpty)
        ..._history([
          for (final v in shown.reversed)
            ListTile(
              title: Text(l.vitalValue(v),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text([
                shortDate(context, v.at),
                timeText(context, v.at.hour * 60 + v.at.minute),
                if (v.c != null) '${l.pulse}: ${l.num(v.c!, 0)}',
              ].join(' · ')),
              trailing: const Icon(Icons.edit_outlined, size: 20),
              onTap: () => addVital(context, kind, v),
            ),
        ]),
    ];
  }
}

IconData vitalIcon(VitalKind? k) => switch (k) {
      null => Icons.monitor_weight_outlined,
      VitalKind.waist => Icons.straighten,
      VitalKind.pressure => Icons.monitor_heart_outlined,
      VitalKind.glucose => Icons.bloodtype_outlined,
    };

/// Waist-to-height ratio with its meaning.
String ratioText(L10n l, double ratio) {
  final risk = l.waistRisk(ratio);
  return '${l.waistRatio}: ${l.num(ratio, 2)}${risk.isEmpty ? '' : ' ($risk)'}';
}

/// Shown where a page needs the profile of a person added for medicines only.
class ProfilePrompt extends StatelessWidget {
  const ProfilePrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    return Panel(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const BodyFormPage(BodyFormMode.edit))),
      child: Row(children: [
        Icon(Icons.person_add_alt, size: 36, color: t.colorScheme.primary),
        const SizedBox(width: 16),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.completeProfile, style: t.textTheme.titleMedium),
            Text(l.completeProfileSub),
          ]),
        ),
        const Icon(Icons.chevron_right),
      ]),
    );
  }
}

class _BmiBadge extends StatelessWidget {
  const _BmiBadge(this.entry);
  final WeightEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l, r = context.store.person.bmiOf(entry);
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
  const _Stats(this.values, this.l, this.unit,
      {this.digits = 1, this.average = false});
  final List<double> values;
  final L10n l;
  final String unit;
  final int digits;

  /// Shows the average instead of the change.
  final bool average;

  @override
  Widget build(BuildContext context) {
    String text(double v) => '${l.num(v, digits)} $unit';
    final diff = values.last - values.first;
    final sign = diff >= .05 ? '+' : diff <= -.05 ? '−' : '';
    return IntrinsicHeight(
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final (icon, label, value) in [
              average
                  ? (
                      Icons.functions,
                      l.average,
                      text(values.reduce((a, b) => a + b) / values.length)
                    )
                  : (Icons.swap_vert, l.change, '$sign${text(diff.abs())}'),
              (Icons.south, l.lowest, text(values.reduce(math.min))),
              (Icons.north, l.highest, text(values.reduce(math.max))),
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
    final l = context.l, p = context.store.person, t = Theme.of(context);
    final now = p.currentKg, goal = p.profile!.goalKg;
    final progress = p.goalProgress;
    final status = progress == null
        ? null
        : progress == 1
            ? l.goalReached
            : l.toGoal(l.mass((now! - goal!).abs()));
    return Panel(
      onTap: () => showSheet(context, const _GoalSheet()),
      child: Row(children: [
        SizedBox.square(
          dimension: 96,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
                value: progress ?? 0,
                strokeWidth: 10,
                strokeCap: StrokeCap.round,
                backgroundColor: t.colorScheme.surfaceContainerHighest),
            Center(
                child: goal == null
                    ? Icon(Icons.flag_outlined,
                        size: 34, color: t.colorScheme.primary)
                    : Text(l.percent((progress ?? 0) * 100),
                        style: t.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700))),
          ]),
        ),
        const SizedBox(width: 20),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(now == null ? '-' : l.mass(now),
                style: t.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text(goal == null ? l.setGoal : '${l.goal}: ${l.mass(goal)}',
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

/// Adds a weight or corrects [entry].
Future<void> addWeight(BuildContext context, [WeightEntry? entry]) =>
    showSheet(context, _WeightSheet(entry));

/// Deletes at once, but offers to take it back.
void _delete(BuildContext context, void Function(Person) remove,
    void Function(Person) restore) {
  final s = context.store, p = s.person, l = context.l;
  Navigator.pop(context);
  s.update(remove, p);
  showMessage(context, l.deleted,
      action: l.undo, onAction: () => s.update(restore, p));
}

class _SheetButtons extends StatelessWidget {
  const _SheetButtons(
      {required this.onSave, this.onDelete, this.deleteLabel});
  final VoidCallback? onSave, onDelete;
  final String? deleteLabel;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(spacing: 12, children: [
          if (onDelete != null)
            Expanded(
                child: TextButton(
                    onPressed: onDelete,
                    child: Text(deleteLabel ?? context.l.delete))),
          Expanded(
              child:
                  FilledButton(onPressed: onSave, child: Text(context.l.save))),
        ]),
      );
}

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
    final l = context.l, s = context.store, p = s.person, e = widget.entry;
    final kg = _kg ?? e?.kg ?? p.currentKg;
    final birth = p.profile!.birth;
    return SheetBody([
      MassSlider(
          label: l.weight, kg: kg, onChanged: (v) => setState(() => _kg = v)),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.event),
        title: Text(l.date),
        trailing: Text(_day == dayOf(DateTime.now())
            ? l.today
            : shortDate(context, _day)),
        // An existing entry keeps its day.
        onTap: e != null
            ? null
            : () async {
                final d = await showDatePicker(
                    context: context,
                    initialDate: _day,
                    firstDate: DateTime(
                        birth.year + minAgeYears, birth.month, birth.day),
                    lastDate: DateTime.now());
                if (d != null && mounted) setState(() => _day = d);
              },
      ),
      _SheetButtons(
          onDelete: e == null
              ? null
              : () => _delete(
                  context,
                  (p) => p.weights = [...p.weights]
                    ..removeWhere((w) => w.day == e.day),
                  (p) => p.restoreWeight(e)),
          onSave: kg == null
              ? null
              : () {
                  s.update((p) => p.putWeight(_day, kg));
                  Navigator.pop(context);
                }),
    ]);
  }
}

/// Adds a measurement or corrects [entry].
Future<void> addVital(BuildContext context, VitalKind kind, [Vital? entry]) =>
    showSheet(context, _VitalSheet(kind, entry));

class _VitalSheet extends StatefulWidget {
  const _VitalSheet(this.kind, this.entry);
  final VitalKind kind;
  final Vital? entry;
  @override
  State<_VitalSheet> createState() => _VitalSheetState();
}

class _VitalSheetState extends State<_VitalSheet> {
  late DateTime _at = widget.entry?.at ?? DateTime.now();
  late double? _a = widget.entry?.a,
      _b = widget.entry?.b,
      _c = widget.entry?.c;

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: _at,
        firstDate: DateTime(now.year - 110),
        lastDate: now);
    if (d != null && mounted) {
      setState(() =>
          _at = DateTime(d.year, d.month, d.day, _at.hour, _at.minute));
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_at));
    if (t != null && mounted) {
      setState(() =>
          _at = DateTime(_at.year, _at.month, _at.day, t.hour, t.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, kind = widget.kind;
    final old = widget.entry;
    Widget whole(String label, double? value, double min, double max,
            double start, String unit, ValueChanged<double> set) =>
        ValueSlider(
            label: label,
            value: value,
            min: min,
            max: max,
            start: start,
            unit: unit,
            onChanged: (v) => setState(() => set(v)));
    final valid =
        _a != null && (kind != VitalKind.pressure || _b != null && _b! < _a!);
    return SheetBody([
      ...switch (kind) {
        VitalKind.waist => [
            ValueSlider(
                label: l.vital(kind),
                value: _a == null ? null : l.toLength(_a!),
                min: l.toLength(40).ceilToDouble(),
                max: l.toLength(200).floorToDouble(),
                start: l.toLength(85),
                step: .5,
                digits: 1,
                unit: l.lengthUnit,
                onChanged: (v) => setState(() => _a = l.fromLength(v)))
          ],
        VitalKind.pressure => [
            whole(l.systolic, _a, 60, 260, 120, '', (v) => _a = v),
            whole(l.diastolic, _b, 30, 160, 80, '', (v) => _b = v),
            if (_c == null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                    onPressed: () => setState(() => _c = 70),
                    icon: const Icon(Icons.add),
                    label: Text(l.addPulse)),
              )
            else
              whole(l.pulse, _c, 30, 220, 70, '', (v) => _c = v),
          ],
        VitalKind.glucose => [
            ValueSlider(
                label: l.vital(kind),
                value: _a == null ? null : l.toGlucose(_a!),
                min: l.mmol ? 1 : 20,
                max: l.mmol ? 33 : 600,
                start: l.toGlucose(100),
                step: l.mmol ? .1 : 1,
                digits: l.mmol ? 1 : 0,
                window: l.mmol ? null : 200,
                unit: l.glucoseUnit,
                onChanged: (v) => setState(() => _a = l.fromGlucose(v)))
          ],
      },
      ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(l.date),
          trailing: Text(dayOf(_at) == dayOf(DateTime.now())
              ? l.today
              : shortDate(context, _at)),
          onTap: _pickDay),
      ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule),
          title: Text(l.time),
          trailing: Text(timeText(context, _at.hour * 60 + _at.minute)),
          onTap: _pickTime),
      _SheetButtons(
          onDelete: old == null
              ? null
              : () => _delete(
                  context,
                  (p) => p.removeVital(old),
                  (p) => p.putVital(old)),
          onSave: !valid
              ? null
              : () {
                  s.update((p) {
                    if (old != null) p.removeVital(old);
                    p.putVital(Vital(kind, _at, _a!, _b, _c));
                  });
                  Navigator.pop(context);
                }),
    ]);
  }
}

class _GoalSheet extends StatefulWidget {
  const _GoalSheet();
  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  double? _kg;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, t = Theme.of(context);
    final p = s.person, profile = p.profile!, r = p.bmi, cm = profile.heightCm;
    if (r == null) return SheetBody([Text(l.noVitals)]);
    final lo = r.healthyKgMin(cm), hi = r.healthyKgMax(cm);
    // Goals in the severely underweight zone are not offered at all.
    final least = r.segments.first.to * cm * cm / 10000;
    // Suggest the nearest healthy weight.
    final kg = math.max(
        least, _kg ?? profile.goalKg ?? p.currentKg!.clamp(lo, hi - .5));
    return SheetBody([
      MassSlider(
          label: l.goal,
          kg: kg,
          minKg: least,
          onChanged: (v) => setState(() => _kg = v)),
      Text('${l.healthyRange}: ${l.mass(lo)} - ${l.mass(hi)}'),
      for (final (show, text) in [
        (kg < lo - .05 || kg > hi + .05, l.goalOutside),
        (r.isChild, l.goalChild),
      ])
        if (show)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              Icon(Icons.info_outline, color: t.colorScheme.error),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
            ]),
          ),
      _SheetButtons(
          deleteLabel: l.remove,
          onDelete: profile.goalKg == null
              ? null
              : () {
                  s.update((p) => p.setGoal(null));
                  Navigator.pop(context);
                },
          onSave: () {
            s.update((p) => p.setGoal(kg));
            Navigator.pop(context);
          }),
    ]);
  }
}
