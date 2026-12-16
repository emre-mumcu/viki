import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'common.dart';

/// Weight over time with the healthy range as a band and the goal as a dashed
/// line. Touch or drag to read a single entry.
class WeightChart extends StatefulWidget {
  const WeightChart(
      {super.key,
      required this.entries,
      required this.healthyMin,
      required this.healthyMax,
      this.goal});
  final List<WeightEntry> entries;
  final double healthyMin, healthyMax;
  final double? goal;

  @override
  State<WeightChart> createState() => _WeightChartState();
}

class _WeightChartState extends State<WeightChart> {
  int? _selected;

  @override
  void didUpdateWidget(WeightChart old) {
    super.didUpdateWidget(old);
    if (old.entries.length != widget.entries.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), c = t.colorScheme;
    final e = widget.entries;
    final sel = _selected == null ? null : e[_selected!];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 24,
        child: sel == null
            ? null
            : Text('${shortDate(context, sel.day)}  ·  ${l.kg(sel.kg)}',
                style: t.textTheme.titleSmall),
      ),
      SizedBox(
        height: 220,
        child: LayoutBuilder(builder: (context, box) {
          final painter = _ChartPainter(
              entries: e,
              healthyMin: widget.healthyMin,
              healthyMax: widget.healthyMax,
              goal: widget.goal,
              selected: _selected,
              scheme: c,
              label: t.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant),
              fmt: l.num,
              firstDate: shortDate(context, e.first.day),
              lastDate: shortDate(context, e.last.day));
          void pick(Offset p) => setState(
              () => _selected = painter.nearest(p.dx, box.biggest));
          return Semantics(
            label: '${l.weight}: ${l.kg(e.first.kg)} - ${l.kg(e.last.kg)}',
            child: GestureDetector(
              onTapDown: (d) => pick(d.localPosition),
              onHorizontalDragUpdate: (d) => pick(d.localPosition),
              child: CustomPaint(size: box.biggest, painter: painter),
            ),
          );
        }),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 16, runSpacing: 4, children: [
        _Key(zoneColor(BmiZone.normal).withValues(alpha: .35), 12, l.healthyRange),
        if (widget.goal != null)
          _Key(c.onSurface, 2, '${l.goal}: ${l.kg(widget.goal!)}'),
      ]),
    ]);
  }
}

class _Key extends StatelessWidget {
  const _Key(this.color, this.height, this.label);
  final Color color;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 16,
            height: height,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]);
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.entries,
    required this.healthyMin,
    required this.healthyMax,
    required this.goal,
    required this.selected,
    required this.scheme,
    required this.label,
    required this.fmt,
    required this.firstDate,
    required this.lastDate,
  }) {
    final values = [for (final e in entries) e.kg, ?goal];
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = math.max(hi - lo, 2.0);
    _step = const [.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0]
        .firstWhere((s) => span / s <= 4, orElse: () => 100);
    _min = ((lo - span * .08) / _step).floor() * _step;
    _max = ((hi + span * .08) / _step).ceil() * _step;
  }

  final List<WeightEntry> entries;
  final double healthyMin, healthyMax;
  final double? goal;
  final int? selected;
  final ColorScheme scheme;
  final TextStyle label;
  final String Function(double, [int]) fmt;
  final String firstDate, lastDate;
  late final double _min, _max, _step;

  static const _left = 38.0, _right = 10.0, _top = 8.0, _bottom = 22.0;

  double _x(int i, Size s) {
    final from = entries.first.day, total = entries.last.day.difference(from);
    final w = s.width - _left - _right;
    if (total.inHours == 0) return _left + w / 2;
    return _left + w * entries[i].day.difference(from).inHours / total.inHours;
  }

  double _y(double kg, Size s) =>
      _top + (s.height - _top - _bottom) * (1 - (kg - _min) / (_max - _min));

  int nearest(double dx, Size s) {
    var best = 0;
    for (var i = 1; i < entries.length; i++) {
      if ((_x(i, s) - dx).abs() < (_x(best, s) - dx).abs()) best = i;
    }
    return best;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final right = size.width - _right, bottom = size.height - _bottom;
    void text(String s, double x, double y, {double align = 0}) {
      final tp = TextPainter(
          text: TextSpan(text: s, style: label),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(x - tp.width * align, y));
    }

    final lo = math.max(healthyMin, _min), hi = math.min(healthyMax, _max);
    if (hi > lo) {
      canvas.drawRect(Rect.fromLTRB(_left, _y(hi, size), right, _y(lo, size)),
          Paint()..color = zoneColor(BmiZone.normal).withValues(alpha: .13));
    }
    final grid = Paint()
      ..color = scheme.outlineVariant.withValues(alpha: .6)
      ..strokeWidth = 1;
    for (var v = _min; v <= _max + _step / 2; v += _step) {
      final y = _y(v, size);
      canvas.drawLine(Offset(_left, y), Offset(right, y), grid);
      text(fmt(v, _step < 1 ? 1 : 0), _left - 8, y - 7, align: 1);
    }
    if (goal != null) {
      final y = _y(goal!, size);
      final p = Paint()
        ..color = scheme.onSurface
        ..strokeWidth = 1.5;
      for (var x = _left; x < right; x += 9) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 5, right), y), p);
      }
    }

    final pts = [
      for (var i = 0; i < entries.length; i++)
        Offset(_x(i, size), _y(entries[i].kg, size))
    ];
    if (pts.length > 1) {
      final line = Path()..addPolygon(pts, false);
      canvas.drawPath(
          Path.from(line)
            ..lineTo(pts.last.dx, bottom)
            ..lineTo(pts.first.dx, bottom)
            ..close(),
          Paint()
            ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                  scheme.primary.withValues(alpha: .22),
                  scheme.primary.withValues(alpha: 0),
                ])
                .createShader(Rect.fromLTRB(_left, _top, right, bottom)));
      canvas.drawPath(
          line,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..color = scheme.primary);
    }
    void dot(Offset p, double r) {
      canvas.drawCircle(p, r + 2, Paint()..color = scheme.surface);
      canvas.drawCircle(p, r, Paint()..color = scheme.primary);
    }

    if (selected != null) {
      final p = pts[selected!];
      canvas.drawLine(Offset(p.dx, _top), Offset(p.dx, bottom),
          Paint()..color = scheme.onSurfaceVariant);
    }
    if (pts.length <= 31) {
      for (final p in pts) {
        dot(p, 4);
      }
    }
    dot(pts[selected ?? pts.length - 1], 6);

    if (pts.length == 1) {
      text(lastDate, pts.first.dx, bottom + 6, align: .5);
    } else {
      text(firstDate, _left, bottom + 6);
      text(lastDate, right, bottom + 6, align: 1);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
