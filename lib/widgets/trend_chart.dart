import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'common.dart';

/// Values at one time; a second one is drawn as its own line.
typedef TrendPoint = ({DateTime at, List<double> values});

/// Measurements over time, with the healthy range as a band and the goal as a
/// dashed line where they apply. Touch or drag to read a single entry.
class TrendChart extends StatefulWidget {
  const TrendChart(
      {super.key,
      required this.points,
      required this.describe,
      this.names = const [],
      this.band,
      this.goal,
      this.goalLabel = ''});
  final List<TrendPoint> points;

  /// Text of the touched entry.
  final String Function(int index) describe;

  /// Names of the lines if there is more than one.
  final List<String> names;
  final (double, double)? band;
  final double? goal;
  final String goalLabel;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _selected;

  @override
  void didUpdateWidget(TrendChart old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), c = t.colorScheme;
    final e = widget.points, sel = _selected;
    final colors = [c.primary, c.tertiary];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 24,
        child: sel == null
            ? null
            : Text('${shortDate(context, e[sel].at)}  ·  ${widget.describe(sel)}',
                style: t.textTheme.titleSmall),
      ),
      SizedBox(
        height: 220,
        child: LayoutBuilder(builder: (context, box) {
          final painter = _ChartPainter(
              points: e,
              colors: colors,
              band: widget.band,
              goal: widget.goal,
              selected: sel,
              scheme: c,
              label: t.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant),
              fmt: l.num,
              firstDate: shortDate(context, e.first.at),
              lastDate: shortDate(context, e.last.at));
          void pick(Offset p) => setState(
              () => _selected = painter.nearest(p.dx, box.biggest));
          return Semantics(
            label: '${widget.describe(0)} - ${widget.describe(e.length - 1)}',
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
        for (final (i, name) in widget.names.indexed) _Key(colors[i], 3, name),
        if (widget.band != null)
          _Key(zoneColor(BmiZone.normal).withValues(alpha: .35), 12,
              l.healthyRange),
        if (widget.goal != null)
          _Key(c.onSurface, 2, widget.goalLabel, dashed: true),
      ]),
    ]);
  }
}

class _Key extends StatelessWidget {
  const _Key(this.color, this.height, this.label, {this.dashed = false});
  final Color color;
  final double height;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < (dashed ? 2 : 1); i++)
          Container(
              width: dashed ? 7 : 16,
              height: height,
              margin: EdgeInsets.only(left: i * 4),
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]);
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.points,
    required this.colors,
    required this.band,
    required this.goal,
    required this.selected,
    required this.scheme,
    required this.label,
    required this.fmt,
    required this.firstDate,
    required this.lastDate,
  }) {
    final values = [for (final e in points) ...e.values, ?goal];
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = math.max(hi - lo, 2.0);
    _step = const [.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0]
        .firstWhere((s) => span / s <= 4, orElse: () => 100);
    _min = ((lo - span * .08) / _step).floor() * _step;
    _max = ((hi + span * .08) / _step).ceil() * _step;
  }

  final List<TrendPoint> points;
  final List<Color> colors;
  final (double, double)? band;
  final double? goal;
  final int? selected;
  final ColorScheme scheme;
  final TextStyle label;
  final String Function(double, [int]) fmt;
  final String firstDate, lastDate;
  late final double _min, _max, _step;

  static const _left = 38.0, _right = 10.0, _top = 8.0, _bottom = 22.0;

  double _x(int i, Size s) {
    final from = points.first.at, total = points.last.at.difference(from);
    final w = s.width - _left - _right;
    if (total.inMinutes == 0) return _left + w / 2;
    return _left + w * points[i].at.difference(from).inMinutes / total.inMinutes;
  }

  double _y(double kg, Size s) =>
      _top + (s.height - _top - _bottom) * (1 - (kg - _min) / (_max - _min));

  int nearest(double dx, Size s) {
    var best = 0;
    for (var i = 1; i < points.length; i++) {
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

    final (bandLo, bandHi) = band ?? (0.0, 0.0);
    final lo = math.max(bandLo, _min), hi = math.min(bandHi, _max);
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

    void dot(Offset p, double r, Color color) {
      canvas.drawCircle(p, r + 2, Paint()..color = scheme.surface);
      canvas.drawCircle(p, r, Paint()..color = color);
    }

    if (selected != null) {
      final x = _x(selected!, size);
      canvas.drawLine(Offset(x, _top), Offset(x, bottom),
          Paint()..color = scheme.onSurfaceVariant);
    }
    final lines = points.first.values.length;
    for (var n = 0; n < lines; n++) {
      final color = colors[n];
      final pts = [
        for (var i = 0; i < points.length; i++)
          Offset(_x(i, size), _y(points[i].values[n], size))
      ];
      if (pts.length > 1) {
        final line = Path()..addPolygon(pts, false);
        if (lines == 1) {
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
                      color.withValues(alpha: .22),
                      color.withValues(alpha: 0),
                    ]).createShader(Rect.fromLTRB(_left, _top, right, bottom)));
        }
        canvas.drawPath(
            line,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..strokeJoin = StrokeJoin.round
              ..color = color);
      }
      if (pts.length <= 31) {
        for (final p in pts) {
          dot(p, 4, color);
        }
      }
      dot(pts[selected ?? pts.length - 1], 6, color);
    }

    if (firstDate == lastDate) {
      text(lastDate, (_left + right) / 2, bottom + 6, align: .5);
    } else {
      text(firstDate, _left, bottom + 6);
      text(lastDate, right, bottom + 6, align: 1);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
