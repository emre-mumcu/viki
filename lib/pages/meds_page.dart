import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'med_edit_page.dart';
import 'people_page.dart';

IconData formIcon(MedForm f) => switch (f) {
      MedForm.pill => Icons.medication,
      MedForm.syrup => Icons.medication_liquid,
      MedForm.injection => Icons.vaccines,
      MedForm.drops => Icons.water_drop,
      MedForm.other => Icons.medical_services,
    };

void openMed(BuildContext context, [Medication? m]) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => MedEditPage(m)));

class MedsPage extends StatefulWidget {
  const MedsPage({super.key});
  @override
  State<MedsPage> createState() => _MedsPageState();
}

class _MedsPageState extends State<MedsPage> {
  /// Days before today, 0 to 6.
  int _ago = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l, p = context.store.person, t = Theme.of(context);
    final today = dayOf(DateTime.now()), day = addDays(today, -_ago);
    final doses = p.dosesOn(day);
    final asNeeded = [
      for (final m in p.meds)
        if (m.planOn(day)
            case MedPlan(kind: PlanKind.asNeeded, paused: false))
          m
    ];
    Widget header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
        child: Text(text, style: t.textTheme.titleMedium));
    return Scaffold(
      appBar: AppBar(title: PersonTitle(l.tabMeds), actions: [
        AddAction(l.add, onPressed: () => openMed(context)),
      ]),
      body: p.meds.isEmpty
          ? const _Empty()
          : PageList(children: [
              Panel(
                padding: 12,
                child: Row(children: [
                  for (var i = 6; i >= 0; i--)
                    Expanded(
                        child: _DayButton(
                            day: addDays(today, -i),
                            selected: i == _ago,
                            onTap: () => setState(() => _ago = i))),
                ]),
              ),
              const SizedBox(height: 12),
              _DayCard(day),
              for (final (i, d) in doses.indexed) ...[
                if (i == 0 ||
                    l.partOfDay(d.minutes) != l.partOfDay(doses[i - 1].minutes))
                  header(l.partOfDay(d.minutes))
                else
                  const SizedBox(height: 8),
                _DoseCard(day: day, dose: d),
              ],
              if (asNeeded.isNotEmpty) ...[
                header(l.plan(PlanKind.asNeeded)),
                Card(
                  child: Column(children: [
                    for (final m in asNeeded)
                      _AsNeeded(med: m, day: day, isToday: _ago == 0),
                  ]),
                ),
              ],
              const SizedBox(height: 8),
              header(l.myMeds),
              Card(
                child: Column(children: [
                  for (final m in p.meds)
                    ListTile(
                      leading: MedIcon(m),
                      title: Text(m.name),
                      subtitle: Text(l.describe(m,
                          date: (d) => shortDate(context, d),
                          time: (x) => timeText(context, x))),
                      trailing: const Icon(Icons.edit_outlined, size: 20),
                      onTap: () => openMed(context, m),
                    ),
                ]),
              ),
            ]),
    );
  }
}

/// Share of the doses taken on one day.
class _Ring extends StatelessWidget {
  const _Ring(this.done, this.total);
  final int done, total;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 64,
      child: Stack(fit: StackFit.expand, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: total == 0 ? 0 : done / total),
          duration: const Duration(milliseconds: 400),
          builder: (_, v, _) => CircularProgressIndicator(
              value: v,
              strokeWidth: 7,
              strokeCap: StrokeCap.round,
              backgroundColor: c.surfaceContainerHighest),
        ),
        Icon(
            total > 0 && done == total
                ? Icons.check_rounded
                : Icons.medication_outlined,
            size: 28,
            color: c.primary),
      ]),
    );
  }
}

/// State of one day.
class _DayCard extends StatelessWidget {
  const _DayCard(this.day);
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    final (done, total) = context.store.person.progress(day);
    return Panel(
      child: Row(children: [
        _Ring(done, total),
        const SizedBox(width: 20),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                day == dayOf(DateTime.now())
                    ? l.today
                    : shortDate(context, day),
                style: t.textTheme.labelLarge),
            Text(
                total == 0
                    ? l.noDoses
                    : done == total
                        ? l.allTaken
                        : l.taken(done, total),
                style: t.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }
}

/// The next medicine with a button to confirm it.
class NextDoseCard extends StatelessWidget {
  const NextDoseCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, t = Theme.of(context);
    final now = DateTime.now(), today = dayOf(now);
    final (done, total) = s.person.progress(today);
    final next = s.person.nextDose(now);
    final day = next?.$1 ?? today, dose = next?.$2;
    final isToday = day == today;
    final late = dose != null &&
        isToday &&
        dose.minutes < now.hour * 60 + now.minute;
    // A dose that is hours away must not look like the thing to do now.
    final soon = late ||
        dose != null && dose.minutes - now.hour * 60 - now.minute <= 60;
    return Panel(
      onTap: onTap,
      child: Column(children: [
        Row(children: [
          _Ring(done, total),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  [
                    late
                        ? l.lateDose
                        : dose != null
                            ? l.nextDose
                            : l.today,
                    if (total > 0)
                      done == total ? l.allTaken : l.taken(done, total),
                  ].join(' · '),
                  style: t.textTheme.labelLarge
                      ?.copyWith(color: late ? t.colorScheme.error : null)),
              Text(dose?.med.name ?? l.noNextDose,
                  style: t.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              if (dose != null)
                Text([
                  if (!isToday)
                    day == addDays(today, 1)
                        ? l.tomorrow
                        : shortDate(context, day),
                  timeText(context, dose.minutes),
                  if (dose.med.dose.isNotEmpty) dose.med.dose,
                ].join(' · ')),
            ]),
          ),
          const Icon(Icons.chevron_right),
        ]),
        if (dose != null && isToday)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              width: double.infinity,
              child: (soon ? FilledButton.icon : FilledButton.tonalIcon)(
                  onPressed: () => s.toggleTaken(day, dose),
                  icon: const Icon(Icons.check),
                  label: Text(l.markTaken)),
            ),
          ),
      ]),
    );
  }
}

/// An as-needed medicine with the times it was taken on a day.
class _AsNeeded extends StatelessWidget {
  const _AsNeeded({required this.med, required this.day, required this.isToday});
  final Medication med;
  final DateTime day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store;
    final times = s.person.takenAsNeeded(day, med);
    return Column(children: [
      ListTile(
        leading: MedIcon(med),
        title: Text(med.name,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: med.dose.isEmpty ? null : Text(med.dose),
        trailing: !isToday
            ? null
            : FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
                onPressed: () {
                  final now = DateTime.now();
                  s.update((p) => p.setTaken(
                      dayOf(now),
                      Person.doseKey(med, now.hour * 60 + now.minute),
                      now.millisecondsSinceEpoch));
                },
                child: Text(l.markTaken)),
      ),
      if (times.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(spacing: 8, children: [
              for (final m in times)
                InputChip(
                    label: Text(timeText(context, m)),
                    deleteButtonTooltipMessage: l.delete,
                    onDeleted: () => s.update((p) =>
                        p.setTaken(day, Person.doseKey(med, m), null))),
            ]),
          ),
        ),
    ]);
  }
}

class MedIcon extends StatelessWidget {
  const MedIcon(this.med, {super.key});
  final Medication med;

  @override
  Widget build(BuildContext context) => CircleAvatar(
      backgroundColor: medColors[med.color],
      child: Icon(formIcon(med.form), color: Colors.white));
}

class _DayButton extends StatelessWidget {
  const _DayButton(
      {required this.day, required this.selected, required this.onTap});
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), c = t.colorScheme;
    final (done, total) = context.store.person.progress(day);
    return Semantics(
      button: true,
      selected: selected,
      label: '${shortDate(context, day)}, '
          '${total == 0 ? l.noDoses : l.taken(done, total)}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            Text(l.weekday(day.weekday), style: t.textTheme.labelMedium),
            const SizedBox(height: 6),
            SizedBox.square(
              dimension: 38,
              child: Stack(fit: StackFit.expand, children: [
                CircularProgressIndicator(
                    value: total == 0 ? 0 : done / total,
                    strokeWidth: 3.5,
                    backgroundColor: total == 0
                        ? Colors.transparent
                        : c.surfaceContainerHighest),
                Container(
                  margin: const EdgeInsets.all(6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? c.primary : null),
                  child: Text('${day.day}',
                      textScaler: TextScaler.noScaling,
                      style: t.textTheme.labelLarge
                          ?.copyWith(color: selected ? c.onPrimary : null)),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

String _takenText(BuildContext context, int at) {
  final d = DateTime.fromMillisecondsSinceEpoch(at);
  return context.l.takenAt(timeText(context, d.hour * 60 + d.minute));
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({required this.day, required this.dose});
  final DateTime day;
  final Dose dose;

  @override
  Widget build(BuildContext context) {
    final s = context.store, t = Theme.of(context), m = dose.med;
    final takenAt = s.person.takenAt(day, dose), taken = takenAt != null;
    final now = DateTime.now();
    final late = !taken &&
        DateTime(day.year, day.month, day.day, 0, dose.minutes).isBefore(now);
    return Card(
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        checkboxScaleFactor: 1.4,
        value: taken,
        onChanged: (_) => s.toggleTaken(day, dose),
        secondary: Opacity(opacity: taken ? .5 : 1, child: MedIcon(m)),
        title: Text(m.name,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: taken ? t.colorScheme.onSurfaceVariant : null)),
        subtitle: Row(children: [
          Icon(
              taken
                  ? Icons.check_circle_outline
                  : late
                      ? Icons.notification_important_outlined
                      : Icons.schedule,
              size: 16,
              color: late ? t.colorScheme.error : null),
          const SizedBox(width: 4),
          Expanded(
              child: Text([
            timeText(context, dose.minutes),
            if (m.dose.isNotEmpty) m.dose,
            if (takenAt != null && takenAt > 0) _takenText(context, takenAt),
          ].join(' · '))),
        ]),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), c = t.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(children: [
          CircleAvatar(
              radius: 64,
              backgroundColor: c.primaryContainer,
              child: Icon(Icons.medication_outlined,
                  size: 64, color: c.onPrimaryContainer)),
          const SizedBox(height: 24),
          Text(l.noMeds,
              textAlign: TextAlign.center, style: t.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l.noMedsSub, textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
