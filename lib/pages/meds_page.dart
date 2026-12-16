import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'med_edit_page.dart';

IconData formIcon(MedForm f) => switch (f) {
      MedForm.pill => Icons.medication,
      MedForm.syrup => Icons.medication_liquid,
      MedForm.injection => Icons.vaccines,
      MedForm.drops => Icons.water_drop,
      MedForm.other => Icons.medical_services,
    };

String timeText(BuildContext c, int minutes) =>
    MaterialLocalizations.of(c).formatTimeOfDay(
        TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(c));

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
    final l = context.l, s = context.store, t = Theme.of(context);
    final today = dayOf(DateTime.now()), day = addDays(today, -_ago);
    final doses = s.dosesOn(day);
    return Scaffold(
      appBar: AppBar(title: Text(l.tabMeds)),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => openMed(context),
          icon: const Icon(Icons.add),
          label: Text(l.addMed)),
      body: s.meds.isEmpty
          ? const _Empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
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
                TodayCard(day: day),
                const SizedBox(height: 12),
                for (final d in doses) ...[
                  _DoseCard(day: day, dose: d),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 12),
                Text(l.myMeds, style: t.textTheme.titleMedium),
                const SizedBox(height: 8),
                Card(
                  child: Column(children: [
                    for (final m in s.meds)
                      ListTile(
                        leading: MedIcon(m),
                        title: Text(m.name),
                        subtitle: Text([
                          if (m.dose.isNotEmpty) m.dose,
                          m.weekdays.length == 7
                              ? l.everyDay
                              : (m.weekdays.toList()..sort())
                                  .map(l.weekday)
                                  .join(', '),
                          m.times.map((x) => timeText(context, x)).join(', '),
                        ].join(' · ')),
                        trailing: const Icon(Icons.edit_outlined, size: 20),
                        onTap: () => openMed(context, m),
                      ),
                  ]),
                ),
              ],
            ),
    );
  }
}

/// Progress ring with the state of one day.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key, required this.day, this.onTap});
  final DateTime day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), c = t.colorScheme;
    final (done, total) = context.store.progress(day);
    final all = total > 0 && done == total;
    return Panel(
      onTap: onTap,
      child: Row(children: [
        SizedBox.square(
          dimension: 72,
          child: Stack(fit: StackFit.expand, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 0 : done / total),
              duration: const Duration(milliseconds: 400),
              builder: (_, v, _) => CircularProgressIndicator(
                  value: v,
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  backgroundColor: c.surfaceContainerHighest),
            ),
            Icon(all ? Icons.check_rounded : Icons.medication_outlined,
                size: 32, color: c.primary),
          ]),
        ),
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
                    : all
                        ? l.allTaken
                        : l.taken(done, total),
                style: t.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ),
        if (onTap != null) const Icon(Icons.chevron_right),
      ]),
    );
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
    final (done, total) = context.store.progress(day);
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

class _DoseCard extends StatelessWidget {
  const _DoseCard({required this.day, required this.dose});
  final DateTime day;
  final Dose dose;

  @override
  Widget build(BuildContext context) {
    final s = context.store, t = Theme.of(context), m = dose.med;
    final taken = s.isTaken(day, dose);
    final now = DateTime.now();
    final late = !taken &&
        DateTime(day.year, day.month, day.day, 0, dose.minutes).isBefore(now);
    return Card(
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        checkboxScaleFactor: 1.4,
        value: taken,
        onChanged: (_) => s.toggleTaken(day, dose),
        secondary: MedIcon(m),
        title: Text(m.name,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                decoration: taken ? TextDecoration.lineThrough : null)),
        subtitle: Row(children: [
          Icon(late ? Icons.notification_important_outlined : Icons.schedule,
              size: 16, color: late ? t.colorScheme.error : null),
          const SizedBox(width: 4),
          Expanded(
              child: Text([
            timeText(context, dose.minutes),
            if (m.dose.isNotEmpty) m.dose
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
