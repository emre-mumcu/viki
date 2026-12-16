import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../widgets/bmi_visuals.dart';
import '../widgets/common.dart';

enum BodyFormMode { onboarding, edit, calculator }

/// Sex, age, height and weight with a live preview. Serves the first start,
/// the profile and the free calculator.
class BodyFormPage extends StatefulWidget {
  const BodyFormPage(this.mode, {super.key});
  final BodyFormMode mode;

  @override
  State<BodyFormPage> createState() => _BodyFormPageState();
}

class _BodyFormPageState extends State<BodyFormPage> {
  var _sex = Sex.female;
  DateTime _birth = DateTime(DateTime.now().year - 35, 1, 1);
  double _height = 168, _weight = 70;
  bool _ready = false;

  bool get _editing => widget.mode == BodyFormMode.edit;
  bool get _calculator => widget.mode == BodyFormMode.calculator;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = context.store, p = s.profile;
    if (p == null) return;
    _sex = p.sex;
    _birth = p.birth;
    _height = p.heightCm;
    _weight = s.currentKg ?? _weight;
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: _birth,
        firstDate: DateTime(now.year - 110),
        lastDate: DateTime(now.year - minAgeYears, now.month, now.day),
        initialDatePickerMode: DatePickerMode.year);
    if (d != null && mounted) setState(() => _birth = d);
  }

  void _save() {
    final s = context.store;
    s.saveProfile(
        Profile(
            sex: _sex,
            birth: _birth,
            heightCm: _height,
            goalKg: s.profile?.goalKg),
        kg: _editing ? null : _weight);
    if (_editing) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), now = DateTime.now();
    final r = BmiResult.compute(
        sex: _sex, birth: _birth, heightCm: _height, weightKg: _weight);
    final onboarding = widget.mode == BodyFormMode.onboarding;
    return Scaffold(
      appBar: onboarding
          ? null
          : AppBar(title: Text(_calculator ? l.calculator : l.profile)),
      bottomNavigationBar: _calculator
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(16),
              child: FilledButton(
                  onPressed: _save, child: Text(onboarding ? l.start : l.save))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (onboarding) ...[
            const SizedBox(height: 8),
            Text(l.welcome,
                style: t.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(l.welcomeSub, style: t.textTheme.bodyLarge),
            const SizedBox(height: 16),
          ],
          Panel(
            child: Row(children: [
              BodyFigure(sex: _sex, result: r, height: 170),
              const SizedBox(width: 12),
              Expanded(
                child: Column(children: [
                  Text(l.bmi, style: t.textTheme.labelLarge),
                  Text(l.num(r.bmi),
                      style: t.textTheme.displayMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ZoneChip(r),
                  const SizedBox(height: 12),
                  Text(
                      '${l.healthyRange}\n${l.num(r.healthyKgMin(_height))} - ${l.kg(r.healthyKgMax(_height))}',
                      textAlign: TextAlign.center,
                      style: t.textTheme.bodyMedium),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Row(spacing: 12, children: [
            for (final s in const [Sex.female, Sex.male])
              Expanded(
                child: _SexCard(
                    selected: _sex == s,
                    icon: s == Sex.female ? Icons.female : Icons.male,
                    label: s == Sex.female ? l.female : l.male,
                    onTap: () => setState(() => _sex = s)),
              ),
          ]),
          const SizedBox(height: 12),
          if (_calculator)
            Panel(
              child: ValueSlider(
                  label: l.age,
                  value: r.ageYears.toDouble(),
                  min: minAgeYears.toDouble(),
                  max: 110,
                  unit: '',
                  onChanged: (v) => setState(() => _birth =
                      DateTime(now.year - v.toInt(), now.month, now.day))),
            )
          else
            Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                leading: const Icon(Icons.cake_outlined),
                title: Text(l.birthDate),
                subtitle: Text(shortDate(context, _birth)),
                trailing:
                    Text(l.years(r.ageYears), style: t.textTheme.titleMedium),
                onTap: _pickBirth,
              ),
            ),
          const SizedBox(height: 12),
          Panel(
            child: ValueSlider(
                label: l.height,
                value: _height,
                min: 90,
                max: 220,
                unit: 'cm',
                onChanged: (v) => setState(() => _height = v)),
          ),
          if (!_editing) ...[
            const SizedBox(height: 12),
            Panel(
              child: ValueSlider(
                  label: l.weight,
                  value: _weight,
                  min: 10,
                  max: 250,
                  step: .1,
                  digits: 1,
                  unit: 'kg',
                  onChanged: (v) => setState(() => _weight = v)),
            ),
          ],
          const SizedBox(height: 16),
          Text(onboarding ? '${l.disclaimer}\n${l.privacy}' : l.disclaimer,
              textAlign: TextAlign.center, style: t.textTheme.bodySmall),
        ]),
      ),
    );
  }
}

class _SexCard extends StatelessWidget {
  const _SexCard(
      {required this.selected,
      required this.icon,
      required this.label,
      required this.onTap});
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final ink = selected ? c.onPrimaryContainer : c.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      child: Card(
        color: selected ? c.primaryContainer : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(children: [
              Icon(icon, size: 36, color: ink),
              Text(label,
                  style: TextStyle(color: ink, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}
