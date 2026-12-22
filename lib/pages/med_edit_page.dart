import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/native.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'meds_page.dart';

class MedEditPage extends StatefulWidget {
  const MedEditPage(this.med, {super.key});

  /// Null adds a new medicine.
  final Medication? med;

  @override
  State<MedEditPage> createState() => _MedEditPageState();
}

class _MedEditPageState extends State<MedEditPage> {
  late final _name = TextEditingController(text: widget.med?.name);
  late final _dose = TextEditingController(text: widget.med?.dose);
  late MedForm _form = widget.med?.form ?? MedForm.pill;
  late int _color = widget.med?.color ?? 0;
  late final MedPlan? _old = widget.med?.plan;
  late PlanKind _kind = _old?.kind ?? PlanKind.weekly;
  late final List<int> _times = [
    ...switch (_old?.times) { null || [] => const [9 * 60], final t => t }
  ];
  // A new weekly plan starts with no day chosen.
  late final Set<int> _days = {
    if (_old?.kind == PlanKind.weekly) ..._old!.weekdays
  };
  late int _every = _old?.every ?? 2;
  late DateTime _start = widget.med?.plans.first.from ?? dayOf(DateTime.now());
  late DateTime? _until = widget.med?.until;
  late final _stock = TextEditingController(text: _number(widget.med?.stock));
  late final _perDose =
      TextEditingController(text: _number(widget.med?.perDose ?? 1));
  bool _nameMissing = false, _daysMissing = false;
  bool _stockWrong = false, _perDoseWrong = false;

  /// A treatment that has begun keeps its start day.
  bool get _started =>
      widget.med != null &&
      !widget.med!.plans.first.from.isAfter(dayOf(DateTime.now()));

  static String _number(double? v) => v == null
      ? ''
      : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _stock.dispose();
    _perDose.dispose();
    super.dispose();
  }

  /// Adds a time, or changes [old].
  Future<void> _pickTime([int? old]) async {
    final at = old ?? 20 * 60;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: at ~/ 60, minute: at % 60));
    if (t == null || !mounted) return;
    final m = t.hour * 60 + t.minute;
    if (!_times.contains(m)) {
      setState(() => _times
        ..remove(old)
        ..add(m)
        ..sort());
    }
  }

  Future<void> _pickDate({required bool end}) async {
    final today = dayOf(DateTime.now());
    final first = end && _start.isAfter(today) ? _start : today;
    final at = end ? _until ?? addDays(first, 6) : _start;
    final d = await showDatePicker(
        context: context,
        initialDate: at.isBefore(first) ? first : at,
        firstDate: first,
        lastDate: addDays(today, 3650));
    if (d == null || !mounted) return;
    setState(() {
      if (end) {
        _until = d;
      } else {
        _start = d;
        if (_until?.isBefore(d) ?? false) _until = null;
      }
    });
  }

  /// Asks for a last day, or for no end.
  Future<void> _pickEnd() async {
    final l = context.l;
    Widget option(IconData icon, String text, bool chosen, bool date) =>
        ListTile(
            leading: Icon(icon),
            title: Text(text),
            trailing: chosen ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, date));
    final date = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (_) => SheetBody([
              option(
                  Icons.event,
                  _until == null
                      ? l.chooseDate
                      : '${l.chooseDate}: ${shortDate(context, _until!)}',
                  _until != null,
                  true),
              option(Icons.all_inclusive, l.noEnd, _until == null, false),
            ]));
    if (date == null || !mounted) return;
    if (date) return _pickDate(end: true);
    setState(() => _until = null);
  }

  /// How the supply is taken, once both amounts are valid.
  Widget _summary(BuildContext context) {
    final total = parseNumber(_stock.text), per = parseNumber(_perDose.text);
    if (total == null || per == null || total <= 0 || per <= 0) {
      return const SizedBox.shrink();
    }
    final t = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: t.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12)),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(Icons.info_outline, color: t.colorScheme.onSecondaryContainer),
            Expanded(
                child: Text(
                    context.l.supplySummary(
                        name: _name.text.trim(),
                        form: _form,
                        total: total,
                        perDose: per,
                        kind: _kind,
                        weekdays: _days,
                        every: _every,
                        times: [for (final m in _times) timeText(context, m)]),
                    style: t.textTheme.bodyMedium?.copyWith(
                        color: t.colorScheme.onSecondaryContainer))),
          ]),
    );
  }

  /// The plan history with the changes applied from today on.
  List<MedPlan> _plans(DateTime today) {
    final times = _kind == PlanKind.asNeeded ? const <int>[] : _times;
    MedPlan plan(DateTime from, {DateTime? anchor, bool paused = false}) =>
        MedPlan(
            kind: _kind,
            from: from,
            times: times,
            weekdays:
                _kind == PlanKind.weekly ? _days : const {1, 2, 3, 4, 5, 6, 7},
            every: _every,
            anchor: anchor,
            paused: paused);
    final old = _old;
    if (!_started || old == null) return [plan(_start)];
    final same = old.kind == _kind &&
        old.every == _every &&
        listEquals(old.times, times) &&
        (_kind != PlanKind.weekly || setEquals(old.weekdays, _days));
    if (same) return widget.med!.plans;
    return widget.med!
        .withPlan(plan(today,
            anchor: old.kind == _kind ? old.anchor : today, paused: old.paused))
        .plans;
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final stock = parseNumber(_stock.text), perDose = parseNumber(_perDose.text);
    final tracked = _stock.text.trim().isNotEmpty;
    setState(() {
      _nameMissing = name.isEmpty;
      _daysMissing = _kind == PlanKind.weekly && _days.isEmpty;
      _stockWrong = tracked && !(stock != null && stock >= 0 && stock < 1e5);
      _perDoseWrong =
          tracked && !(perDose != null && perDose > 0 && perDose < 1e4);
    });
    if (_nameMissing || _daysMissing || _stockWrong || _perDoseWrong) return;
    final store = context.store, l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final today = dayOf(DateTime.now());
    final med = Medication(
      id: widget.med?.id ?? newId(),
      name: name,
      dose: _dose.text.trim(),
      form: _form,
      color: _color,
      plans: _plans(today),
      until: _until,
      stock: tracked ? stock : null,
      perDose: tracked ? perDose! : widget.med?.perDose ?? 1,
    );
    store.update((p) => p.saveMed(med, today));
    Navigator.pop(context);
    if (store.reminders &&
        med.plan.hasTimes &&
        !await Native.requestNotifications()) {
      messenger.showSnackBar(SnackBar(content: Text(l.remindersDenied)));
    }
  }

  void _togglePause() {
    final m = widget.med!, today = dayOf(DateTime.now());
    context.store
        .update((p) => p.saveMed(m.pause(!m.plan.paused, today), today));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = context.store, l = context.l, m = widget.med!;
    if (await confirm(context, l.deleteMed(m.name), l.deleteMedSub) &&
        mounted) {
      store.update((p) => p.removeMed(m));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    final med = widget.med;
    final ended = med?.until?.isBefore(dayOf(DateTime.now())) ?? false;
    Widget section(String title, List<Widget> children, {Widget? below}) =>
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Panel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(title, style: t.textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 4, children: children),
              ?below,
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.med == null ? l.addMed : l.editMed),
          actions: [
            if (widget.med != null)
              IconButton(
                  tooltip: l.delete,
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline)),
          ]),
      bottomNavigationBar: BottomBar(
          children: [FilledButton(onPressed: _save, child: Text(l.save))]),
      body: PageList(top: 16, children: [
        Center(
          child: CircleAvatar(
              radius: 44,
              backgroundColor: medColors[_color],
              child: Icon(formIcon(_form), size: 48, color: Colors.white)),
        ),
        const SizedBox(height: 20),
        TextField(
            controller: _name,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {
              if (_nameMissing) setState(() => _nameMissing = false);
            },
            decoration: InputDecoration(
                counterText: '',
                labelText: l.medName,
                errorText: _nameMissing ? l.needName : null)),
        const SizedBox(height: 12),
        TextField(
            controller: _dose,
            maxLength: 60,
            decoration:
                InputDecoration(counterText: '', labelText: l.medDose)),
        section(l.medForm, [
          for (final f in MedForm.values)
            ChoiceChip(
                avatar: Icon(formIcon(f)),
                showCheckmark: false,
                label: Text(l.form(f)),
                selected: _form == f,
                onSelected: (_) => setState(() => _form = f)),
        ]),
        section(l.color, [
          for (final (i, c) in medColors.indexed)
            IconButton(
                tooltip: '${l.color} ${i + 1}',
                isSelected: _color == i,
                style: IconButton.styleFrom(
                    backgroundColor: c, foregroundColor: Colors.white),
                onPressed: () => setState(() => _color = i),
                icon: Icon(_color == i ? Icons.check : null)),
        ]),
        section(l.schedule, [
          for (final k in PlanKind.values)
            ChoiceChip(
                showCheckmark: false,
                label: Text(l.plan(k)),
                selected: _kind == k,
                onSelected: (_) => setState(() => _kind = k)),
        ],
            below: _kind != PlanKind.interval
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(children: [
                      Expanded(
                          child: Text(l.everyDays(_every),
                              style: t.textTheme.titleMedium)),
                      IconButton.filledTonal(
                          tooltip: l.decrease,
                          onPressed: _every > 2
                              ? () => setState(() => _every--)
                              : null,
                          icon: const Icon(Icons.remove)),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                          tooltip: l.increase,
                          onPressed: _every < 90
                              ? () => setState(() => _every++)
                              : null,
                          icon: const Icon(Icons.add)),
                    ]),
                  )),
        if (_kind == PlanKind.weekly)
          section(l.days, [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                  showCheckmark: false,
                  label: Text(l.weekday(d)),
                  selected: _days.contains(d),
                  onSelected: (on) => setState(() {
                        if (on) {
                          _days.add(d);
                        } else {
                          _days.remove(d);
                        }
                        _daysMissing = false;
                      })),
          ],
              below: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(spacing: 8, children: [
                  if (_daysMissing)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(l.needDays,
                          style: t.textTheme.bodySmall
                              ?.copyWith(color: t.colorScheme.error)),
                    ),
                  TextButton(
                      onPressed: _days.length == 7
                          ? null
                          : () => setState(() {
                                _days.addAll([1, 2, 3, 4, 5, 6, 7]);
                                _daysMissing = false;
                              }),
                      child: Text(l.allDays)),
                  TextButton(
                      onPressed: _days.isEmpty
                          ? null
                          : () => setState(_days.clear),
                      child: Text(l.clearDays)),
                ]),
              )),
        if (_kind != PlanKind.asNeeded)
          section(l.times, [
            for (final m in _times)
              InputChip(
                  label: Text(timeText(context, m)),
                  onPressed: () => _pickTime(m),
                  deleteButtonTooltipMessage: l.delete,
                  // At least one time must remain.
                  onDeleted: _times.length == 1
                      ? null
                      : () => setState(() => _times.remove(m))),
            ActionChip(
                avatar: const Icon(Icons.add),
                label: Text(l.addTime),
                onPressed: _pickTime),
          ]),
        section(l.period, [
          if (!_started)
            ActionChip(
                avatar: const Icon(Icons.event),
                label: Text('${l.startDate}: ${shortDate(context, _start)}'),
                onPressed: () => _pickDate(end: false)),
          ActionChip(
              avatar: const Icon(Icons.event_available),
              label: Text('${l.endDate}: '
                  '${_until == null ? l.noEnd : shortDate(context, _until!)}'),
              onPressed: _pickEnd),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Panel(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.stock, style: t.textTheme.titleMedium),
                  Text(l.stockSub, style: t.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  for (final (field, label, wrong) in [
                    (_stock, l.stockLeft, _stockWrong),
                    (_perDose, l.perDose, _perDoseWrong),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: TextField(
                          controller: field,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                              fillColor: t.colorScheme.surfaceContainerLow,
                              labelText: label,
                              errorMaxLines: 2,
                              errorText: wrong ? l.badNumber : null)),
                    ),
                  ListenableBuilder(
                      listenable: Listenable.merge([_name, _stock, _perDose]),
                      builder: (context, _) => _summary(context)),
                ]),
          ),
        ),
        if (med != null && !ended) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
              onPressed: _togglePause,
              icon: Icon(med.plan.paused ? Icons.play_arrow : Icons.pause),
              label: Text(med.plan.paused ? l.resume : l.pause)),
        ],
      ]),
    );
  }
}
