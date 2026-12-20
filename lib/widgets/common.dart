import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/native.dart';
import '../core/store.dart';

/// Rounded card with padding.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = 20});
  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  Widget build(BuildContext context) => Card(
      child: InkWell(
          onTap: onTap,
          child: Padding(padding: EdgeInsets.all(padding), child: child)));
}

class StatTile extends StatelessWidget {
  const StatTile(
      {super.key,
      required this.icon,
      required this.label,
      required this.value,
      this.onTap});
  final IconData icon;
  final String label, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Panel(
      padding: 16,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: t.colorScheme.primary),
        const SizedBox(height: 10),
        Text(value,
            style:
                t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        Text(label,
            style: t.textTheme.bodySmall
                ?.copyWith(color: t.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

/// Tiles in rows of two, equally tall within a row.
class TileGrid extends StatelessWidget {
  const TileGrid(this.tiles, {super.key});
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Column(spacing: 12, children: [
        for (var i = 0; i < tiles.length; i += 2)
          IntrinsicHeight(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: tiles[i]),
                  if (i + 1 < tiles.length) Expanded(child: tiles[i + 1]),
                ]),
          ),
      ]);
}

/// Large value with a slider and fine adjustment buttons. A tap on the value
/// opens a text field. A null value has not been chosen yet.
class ValueSlider extends StatefulWidget {
  const ValueSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.start,
    required this.onChanged,
    this.unit = '',
    this.step = 1,
    this.digits = 0,
    this.window,
    this.format,
    this.parse,
  });
  final String label, unit;
  final double? value;
  final double min, max, step;

  /// Where the slider rests while there is no value.
  final double start;
  final int digits;

  /// Lets the slider cover only this much around the value, which makes it
  /// precise; other values can still be typed.
  final double? window;
  final String Function(double)? format;
  final double? Function(String)? parse;
  final ValueChanged<double> onChanged;

  @override
  State<ValueSlider> createState() => _ValueSliderState();
}

class _ValueSliderState extends State<ValueSlider> {
  double? _centre;

  @override
  void initState() {
    super.initState();
    _centre = widget.value;
  }

  void _set(double v) => widget.onChanged(double.parse(
      v.clamp(widget.min, widget.max).toStringAsFixed(widget.digits)));

  String _text(double v) =>
      widget.format?.call(v) ??
      '${context.l.num(v, widget.digits)} ${widget.unit}'.trim();

  Future<void> _type() async {
    final v = await showDialog<double>(
        context: context,
        builder: (_) => _NumberDialog(
            title: widget.label,
            unit: widget.unit,
            min: widget.min,
            max: widget.max,
            format: _text,
            parse: widget.parse ?? parseNumber,
            keyboard: widget.parse == null
                ? TextInputType.numberWithOptions(decimal: widget.digits > 0)
                : TextInputType.datetime));
    if (v == null || !mounted) return;
    _centre = v;
    _set(v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), l = context.l, w = widget, v = w.value;
    var lo = w.min, hi = w.max;
    final half = (w.window ?? 0) / 2, centre = _centre;
    if (half > 0 && centre != null) {
      lo = (centre - half).clamp(w.min, w.max);
      hi = (centre + half).clamp(w.min, w.max);
      if (v != null && v < lo) lo = v;
      if (v != null && v > hi) hi = v;
    }
    // A wide range is too coarse for single decimals.
    final fine = w.digits == 0 || hi - lo <= 60;
    return Column(children: [
      Row(children: [
        Expanded(child: Text(w.label, style: t.textTheme.titleMedium)),
        IconButton.filledTonal(
            tooltip: l.decrease,
            onPressed: v != null && v > w.min ? () => _set(v - w.step) : null,
            icon: const Icon(Icons.remove)),
        Tooltip(
          message: l.typeValue,
          child: InkWell(
            onTap: _type,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minWidth: 108, minHeight: 48),
              alignment: Alignment.center,
              child: Text(v == null ? '–' : _text(v),
                  textAlign: TextAlign.center,
                  style: t.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.dotted,
                      decorationColor: t.colorScheme.outline)),
            ),
          ),
        ),
        IconButton.filledTonal(
            tooltip: l.increase,
            onPressed: v != null && v < w.max ? () => _set(v + w.step) : null,
            icon: const Icon(Icons.add)),
      ]),
      Slider(
          value: (v ?? w.start).clamp(lo, hi),
          min: lo,
          max: hi,
          semanticFormatterCallback: (v) => '${w.label} ${_text(v)}',
          onChanged: (v) => _set(fine ? v : (v * 2).round() / 2)),
    ]);
  }
}

double? parseNumber(String s) =>
    double.tryParse(s.trim().replaceAll(',', '.'));

class _NumberDialog extends StatefulWidget {
  const _NumberDialog(
      {required this.title,
      required this.unit,
      required this.min,
      required this.max,
      required this.format,
      required this.parse,
      required this.keyboard});
  final String title, unit;
  final double min, max;
  final String Function(double) format;
  final double? Function(String) parse;
  final TextInputType keyboard;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final v = widget.parse(_text.text);
    if (v == null || !(v >= widget.min && v <= widget.max)) {
      setState(() => _error = context.l
          .outOfRange(widget.format(widget.min), widget.format(widget.max)));
    } else {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: widget.keyboard,
          // Keeps the focus when the value is rejected.
          onEditingComplete: _submit,
          decoration: InputDecoration(
              suffixText: widget.unit, errorText: _error, errorMaxLines: 2)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(onPressed: _submit, child: Text(l.ok)),
      ],
    );
  }
}

/// Weight in kg, shown in the unit of the user.
class MassSlider extends StatelessWidget {
  const MassSlider(
      {super.key,
      required this.label,
      required this.kg,
      required this.onChanged,
      this.minKg = 10});
  final String label;
  final double? kg;
  final double minKg;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return ValueSlider(
        key: ValueKey(l.imperial),
        label: label,
        value: kg == null ? null : l.toMass(kg!),
        min: l.toMass(minKg).ceilToDouble(),
        max: l.toMass(250).floorToDouble(),
        start: l.toMass(70),
        step: .1,
        digits: 1,
        window: l.toMass(20),
        unit: l.massUnit,
        onChanged: (v) => onChanged(l.fromMass(v)));
  }
}

/// Body height in cm, shown as feet and inches where those are used.
class HeightSlider extends StatelessWidget {
  const HeightSlider({super.key, required this.cm, required this.onChanged});
  final double? cm;
  final ValueChanged<double> onChanged;

  /// Reads 5'6", 5 6 or plain inches.
  static double? _inches(String s) {
    final n = [
      for (final m in RegExp(r'\d+([.,]\d+)?').allMatches(s)) parseNumber(m[0]!)!
    ];
    return switch (n) {
      [final feet, final inches] => feet * 12 + inches,
      [final v] => v < 9 ? v * 12 : v,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return l.imperial
        ? ValueSlider(
            label: l.height,
            value: cm == null ? null : cm! / 2.54,
            min: 35,
            max: 87,
            start: 67,
            format: l.feet,
            parse: _inches,
            onChanged: (v) => onChanged(v * 2.54))
        : ValueSlider(
            label: l.height,
            value: cm,
            min: 90,
            max: 220,
            start: 170,
            unit: 'cm',
            onChanged: onChanged);
  }
}

/// Scrolling page body that stays readable on tablets and in landscape.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.top = 4});
  final List<Widget> children;
  final double top;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, box) => ListView(
          padding: EdgeInsets.fromLTRB(
              math.max(16, (box.maxWidth - 640) / 2),
              top,
              math.max(16, (box.maxWidth - 640) / 2),
              24),
          children: children));
}

/// Centres a bottom button within the same width as [PageList].
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children)),
      ));
}

/// Labelled action for the app bar, where it never covers content.
class AddAction extends StatelessWidget {
  const AddAction(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(right: 12),
      child: FilledButton.icon(
          style: FilledButton.styleFrom(
              minimumSize: const Size(64, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: onPressed,
          icon: const Icon(Icons.add, size: 20),
          label: Text(label)));
}

/// Scrolling content of a bottom sheet.
class SheetBody extends StatelessWidget {
  const SheetBody(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: MediaQuery.viewInsetsOf(context),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: children)),
        ),
      );
}

Future<void> showSheet(BuildContext context, Widget child) =>
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => child);

void showMessage(BuildContext context, String text,
    {String? action, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
        content: Text(text),
        persist: false,
        action: action == null
            ? null
            : SnackBarAction(label: action, onPressed: onAction!)));
}

/// A time given as minutes after midnight.
String timeText(BuildContext c, int minutes) =>
    MaterialLocalizations.of(c).formatTimeOfDay(
        TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(c));

String displayName(BuildContext c, Person p) =>
    p.name.isEmpty ? c.l.me : p.name;

Future<bool> confirm(BuildContext context, String title, String body,
        {String? action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.l.cancel)),
          TextButton(
              style: TextButton.styleFrom(
                  foregroundColor: action == null
                      ? Theme.of(c).colorScheme.error
                      : null),
              onPressed: () => Navigator.pop(c, true),
              child: Text(action ?? c.l.delete)),
        ],
      ),
    ) ??
    false;

String shortDate(BuildContext c, DateTime d) =>
    MaterialLocalizations.of(c).formatShortDate(d);

/// Opens a web page in the browser; shows the address if there is none.
Future<void> openLink(BuildContext context, String address) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await Native.openUrl('https://$address');
  } on PlatformException {
    messenger.showSnackBar(SnackBar(content: Text(address)));
  }
}
