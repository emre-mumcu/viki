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
      {super.key, required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Panel(
      padding: 16,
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

/// Large value with a slider and fine adjustment buttons.
class ValueSlider extends StatelessWidget {
  const ValueSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.onChanged,
    this.step = 1,
    this.digits = 0,
  });
  final String label, unit;
  final double value, min, max, step;
  final int digits;
  final ValueChanged<double> onChanged;

  void _set(double v) =>
      onChanged(double.parse(v.clamp(min, max).toStringAsFixed(digits)));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), l = context.l;
    return Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: t.textTheme.titleMedium)),
        IconButton.filledTonal(
            tooltip: l.decrease,
            onPressed: value > min ? () => _set(value - step) : null,
            icon: const Icon(Icons.remove)),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 108),
          child: Text('${l.num(value, digits)} $unit'.trim(),
              textAlign: TextAlign.center,
              style:
                  t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ),
        IconButton.filledTonal(
            tooltip: l.increase,
            onPressed: value < max ? () => _set(value + step) : null,
            icon: const Icon(Icons.add)),
      ]),
      Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          semanticFormatterCallback: (v) => '$label ${l.num(v, digits)} $unit',
          onChanged: (v) => _set(digits == 0 ? v : (v * 2).round() / 2)),
    ]);
  }
}

Future<bool> confirm(BuildContext context, String title, String body) async =>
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
                  foregroundColor: Theme.of(c).colorScheme.error),
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.l.delete)),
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
