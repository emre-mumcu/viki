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
  late final List<int> _times = [...widget.med?.times ?? const [9 * 60]];
  late final Set<int> _days = {
    ...widget.med?.weekdays ?? const {1, 2, 3, 4, 5, 6, 7}
  };
  bool _nameMissing = false;

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final t = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 20, minute: 0));
    if (t == null || !mounted) return;
    final m = t.hour * 60 + t.minute;
    if (!_times.contains(m)) {
      setState(() => _times
        ..add(m)
        ..sort());
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _nameMissing = true);
    final store = context.store, l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    store.saveMed(Medication(
      id: widget.med?.id ??
          DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      name: name,
      dose: _dose.text.trim(),
      form: _form,
      color: _color,
      times: _times,
      weekdays: _days,
      since: widget.med?.since ?? dayOf(DateTime.now()),
    ));
    Navigator.pop(context);
    if (store.reminders && !await Native.requestNotifications()) {
      messenger.showSnackBar(SnackBar(content: Text(l.remindersDenied)));
    }
  }

  Future<void> _delete() async {
    final store = context.store, l = context.l, m = widget.med!;
    if (await confirm(context, l.deleteMed(m.name), l.deleteMedSub) &&
        mounted) {
      store.removeMed(m);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Panel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(title, style: t.textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 4, children: children),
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
      bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: FilledButton(onPressed: _save, child: Text(l.save))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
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
        section(l.times, [
          for (final m in _times)
            InputChip(
                label: Text(timeText(context, m)),
                deleteButtonTooltipMessage: l.delete,
                // At least one time must remain.
                onDeleted: _times.length == 1
                    ? null
                    : () => setState(() => _times.remove(m))),
          ActionChip(
              avatar: const Icon(Icons.add),
              label: Text(l.addTime),
              onPressed: _addTime),
        ]),
        section(l.days, [
          for (var d = 1; d <= 7; d++)
            FilterChip(
                showCheckmark: false,
                label: Text(l.weekday(d)),
                selected: _days.contains(d),
                onSelected: (on) => setState(() {
                      if (on) {
                        _days.add(d);
                      } else if (_days.length > 1) {
                        _days.remove(d);
                      }
                    })),
        ]),
      ]),
    );
  }
}
