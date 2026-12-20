import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/models.dart';
import '../core/native.dart';
import '../core/store.dart';
import '../widgets/bmi_visuals.dart';
import '../widgets/common.dart';
import 'backup.dart';

enum BodyFormMode { onboarding, add, edit, calculator }

/// Sex, age, height and weight with a live preview. Serves the first start,
/// new and existing people and the free calculator.
class BodyFormPage extends StatefulWidget {
  const BodyFormPage(this.mode, {super.key, this.person});
  final BodyFormMode mode;

  /// The person to edit; the one on screen by default.
  final Person? person;

  @override
  State<BodyFormPage> createState() => _BodyFormPageState();
}

class _BodyFormPageState extends State<BodyFormPage> {
  final _name = TextEditingController();

  // Nothing is chosen in advance, so that made-up values are never saved.
  Sex? _sex;
  DateTime? _birth;
  double? _height, _weight;
  bool _ready = false, _askWeight = true;

  bool get _editing => widget.mode == BodyFormMode.edit;
  bool get _calculator => widget.mode == BodyFormMode.calculator;
  bool get _onboarding => widget.mode == BodyFormMode.onboarding;

  bool get _complete =>
      _sex != null &&
      _birth != null &&
      _height != null &&
      (!_askWeight || _weight != null);
  bool get _untouched =>
      _sex == null && _birth == null && _height == null && _weight == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = context.store;
    final person = s.people.isEmpty ? null : widget.person ?? s.person;
    final p = person?.profile;
    if (_calculator) {
      final now = DateTime.now();
      _sex = p?.sex ?? Sex.female;
      _birth = p?.birth ?? DateTime(now.year - 35, now.month, now.day);
      _height = p?.heightCm ?? 168;
      _weight = person?.currentKg ?? 70;
    } else if (_editing) {
      _name.text = person!.name;
      _sex = p?.sex;
      _birth = p?.birth;
      _height = p?.heightCm;
      _weight = person.currentKg;
      _askWeight = person.weights.isEmpty;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: _birth ?? DateTime(now.year - 35, now.month, now.day),
        firstDate: DateTime(now.year - 110),
        lastDate: DateTime(now.year - minAgeYears, now.month, now.day),
        initialDatePickerMode: DatePickerMode.year);
    if (d != null && mounted) setState(() => _birth = d);
  }

  void _save({bool withProfile = true}) {
    final s = context.store;
    void apply(Person p) {
      p.name = _name.text.trim();
      if (!withProfile || !_complete) return;
      final old = p.profile;
      p.profile = Profile(
          sex: _sex!,
          birth: _birth!,
          heightCm: _height!,
          goalKg: old?.goalKg,
          goalStartKg: old?.goalStartKg);
      if (_askWeight) p.putWeight(DateTime.now(), _weight!);
    }

    if (_editing) {
      s.update(apply, widget.person);
    } else {
      final p = Person(id: newId());
      apply(p);
      s.addPerson(p);
    }
    if (!_onboarding) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    final now = DateTime.now();
    final named = _onboarding || _editing || _name.text.trim().isNotEmpty;
    final r = _complete && _weight != null
        ? BmiResult.compute(
            sex: _sex!, birth: _birth!, heightCm: _height!, weightKg: _weight!)
        : null;
    final years = _birth == null ? null : ageInMonths(_birth!, now) ~/ 12;
    final preview = r == null
        ? const <Widget>[]
        : [
            Panel(
              child: Row(children: [
                BodyFigure(sex: _sex!, result: r, height: 170),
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
                        '${l.healthyRange}\n${l.mass(r.healthyKgMin(_height!))} - ${l.mass(r.healthyKgMax(_height!))}',
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodyMedium),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
          ];
    return Scaffold(
      appBar: _onboarding
          ? null
          : AppBar(
              title: Text(_calculator
                  ? l.calculator
                  : _editing
                      ? l.profile
                      : l.addPerson)),
      bottomNavigationBar: _calculator
          ? null
          : BottomBar(children: [
              FilledButton(
                  onPressed: named && (_complete || (_editing && _untouched))
                      ? _save
                      : null,
                  child: Text(_onboarding ? l.start : l.save)),
              if (!_editing)
                TextButton(
                    onPressed: named ? () => _save(withProfile: false) : null,
                    child: Text(l.skipProfile)),
            ]),
      body: SafeArea(
        child: PageList(top: 16, children: [
          if (_onboarding) ...[
            const SizedBox(height: 8),
            Text(l.welcome,
                style: t.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(l.welcomeSub, style: t.textTheme.bodyLarge),
            const SizedBox(height: 16),
            if (context.store.loadFailed) ...[
              Panel(child: Text(l.loadError)),
              const SizedBox(height: 12),
            ],
            if (Native.hasFiles) ...[
              Card(
                child: ListTile(
                    leading: const Icon(Icons.settings_backup_restore),
                    title: Text(l.restore),
                    onTap: () => restoreBackup(context)),
              ),
              const SizedBox(height: 12),
            ],
          ] else if (!_calculator) ...[
            TextField(
                controller: _name,
                maxLength: 30,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    counterText: '', labelText: l.personName)),
            const SizedBox(height: 12),
          ],
          if (_calculator) ...preview,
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
                  value: years!.toDouble(),
                  min: minAgeYears.toDouble(),
                  max: 110,
                  start: 35,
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
                subtitle: Text(
                    _birth == null ? l.notSet : shortDate(context, _birth!)),
                trailing: years == null
                    ? const Icon(Icons.chevron_right)
                    : Text(l.years(years), style: t.textTheme.titleMedium),
                onTap: _pickBirth,
              ),
            ),
          const SizedBox(height: 12),
          Panel(
              child: HeightSlider(
                  cm: _height, onChanged: (v) => setState(() => _height = v))),
          if (_askWeight) ...[
            const SizedBox(height: 12),
            Panel(
                child: MassSlider(
                    label: l.weight,
                    kg: _weight,
                    onChanged: (v) => setState(() => _weight = v))),
          ],
          const SizedBox(height: 12),
          // Below the form, so that it does not push the sliders away.
          if (!_calculator) ...preview,
          if (_onboarding && Native.hasFiles) ...[
            const Card(child: CloudBackupTile()),
            const SizedBox(height: 12),
          ],
          Text(_onboarding ? '${l.disclaimer}\n${l.privacy}' : l.disclaimer,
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
