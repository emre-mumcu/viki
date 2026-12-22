import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/bmi.dart';
import '../core/store.dart';
import '../core/theme.dart';

/// Half-circle BMI scale with the zones for this age and sex.
class BmiGauge extends StatelessWidget {
  const BmiGauge(this.result, {super.key});
  final BmiResult result;

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    final zoneName = l.zone(result.zone, child: result.isChild);
    return Semantics(
      label: '${l.bmi} ${l.num(result.bmi)}, $zoneName',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1.75,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: result.scaleMin, end: result.bmi),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => CustomPaint(
            painter: _GaugePainter(
                result, v, t.colorScheme, t.textTheme.labelSmall!, l.num),
            child: Align(
              alignment: const Alignment(0, .9),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(l.bmi, style: t.textTheme.labelLarge),
                Text(l.num(v),
                    style: t.textTheme.displaySmall
                        ?.copyWith(fontWeight: FontWeight.w700, height: 1.1)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.r, this.value, this.scheme, this.label, this.fmt);
  final BmiResult r;
  final double value;
  final ColorScheme scheme;
  final TextStyle label;
  final String Function(double, [int]) fmt;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = .012;
    // Thinner on the small gauge of the overview.
    final stroke = (size.width / 17).clamp(12.0, 20.0);
    final c = Offset(size.width / 2, size.height * .92);
    final radius = math.min(size.width / 2 - 30, size.height * .92 - 28);
    final rect = Rect.fromCircle(center: c, radius: radius);
    double angle(double v) =>
        math.pi *
        (1 + ((v - r.scaleMin) / (r.scaleMax - r.scaleMin)).clamp(0.0, 1.0));

    for (final s in r.segments) {
      final a = angle(s.from), b = angle(s.to);
      canvas.drawArc(
          rect,
          a + gap,
          math.max(.01, b - a - 2 * gap),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = zoneColor(s.zone));
      if (s.from == r.scaleMin) continue;
      final tp = TextPainter(
          text: TextSpan(
              text: fmt(s.from, s.from == s.from.roundToDouble() ? 0 : 1),
              style: label.copyWith(color: scheme.onSurfaceVariant)),
          textDirection: TextDirection.ltr)
        ..layout();
      final p = c + Offset.fromDirection(a, radius + stroke / 2 + 13);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
    final knob = c + Offset.fromDirection(angle(value), radius);
    canvas.drawCircle(knob, stroke * .8, Paint()..color = scheme.surface);
    canvas.drawCircle(knob, stroke * .55, Paint()..color = scheme.onSurface);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.r != r || old.scheme != scheme;
}

/// Body silhouette that grows with the BMI. [goalBmi] adds a dashed outline.
class BodyFigure extends StatelessWidget {
  const BodyFigure(
      {super.key,
      required this.sex,
      required this.result,
      this.goalBmi,
      this.height = 190});
  final Sex sex;
  final BmiResult result;
  final double? goalBmi;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: result.bmi),
          duration: const Duration(milliseconds: 350),
          builder: (context, v, _) => CustomPaint(
            size: Size(height * .62, height),
            painter: _BodyPainter(
                sex,
                v,
                result.ageYears,
                zoneColor(result.zone),
                goalBmi,
                Theme.of(context).colorScheme.onSurface),
          ),
        ),
      );
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.sex, this.bmi, this.age, this.color, this.goal, this.ink);
  final Sex sex;
  final double bmi;
  final int age;
  final Color color, ink;
  final double? goal;

  static const _skin = Color(0xFFE2B48E), _hair = Color(0xFF4A3426);
  static const cx = 31.0;

  /// A smooth closed curve through [p], mirrored around the centre when
  /// [mirror] is set; each point is (offset from the centre, y).
  static Path _curve(List<(double, double)> p, {bool mirror = true, double side = 1}) {
    final pts = [
      for (final (x, y) in p) Offset(cx + side * x, y),
      if (mirror)
        for (final (x, y) in p.reversed) Offset(cx - x, y),
    ];
    final path = Path();
    Offset mid(int i) => (pts[i % pts.length] + pts[(i + 1) % pts.length]) / 2;
    path.moveTo(mid(0).dx, mid(0).dy);
    for (var i = 1; i <= pts.length; i++) {
      final c = pts[i % pts.length], m = mid(i);
      path.quadraticBezierTo(c.dx, c.dy, m.dx, m.dy);
    }
    return path..close();
  }

  /// Head, trunk with legs, arms and hair in a 62 x 100 box.
  ({Path head, Path trunk, List<Path> arms, Path hairBack, Path hairTop}) _parts(
      double bmi) {
    final child = (1 - (age - 5) / 13).clamp(0.0, 1.0);
    // A healthy child's BMI is lower than an adult's, so shift the scale.
    final f = ((bmi - (14 - 2 * child)) / (26 - 4 * child)).clamp(0.0, 1.0);
    final male = sex == Sex.male;
    final adult = 1 - child;
    // Half widths.
    final s = (male ? 10.8 : 9.4) - 1.6 * child + 3.2 * f;
    final c = (male ? 9.6 : 8.9) - 1.2 * child + 4.6 * f;
    final w = (male ? 8.0 : 6.6 + .8 * child) + 8.5 * f;
    final h = (male ? 8.7 : 10.2 - 1.6 * child) + 6.8 * f;
    final n = (male ? 2.7 : 2.25) + 1.4 * f;
    final hh = 13.0 * (1 + .18 * child), hw = hh * .37 + .5 * f;
    final hy = hh / 2 + .4;

    final head = Path()
      ..addOval(Rect.fromCenter(
          center: Offset(cx, hy), width: hw * 2, height: hh));
    final knee = h * .52 + 2 + 1.2 * f, kneeW = 3.9 + 1.6 * f;
    final ankle = h * .42 + 1.4, ankleW = 2.3 + .5 * f;
    final trunk = _curve([
      (n, hh - 1.5),
      (n, hh + 2),
      (n + 3, hh + 3.6),
      (s - 1, hh + 5.4),
      (s, hh + 8),
      (c, 28),
      if (!male && adult > 0) (c + .5 * adult, 31),
      ((c + w) / 2, 35),
      (w, 39),
      ((w + h) / 2 + .4, 44),
      (h, 49.5),
      (h - .2, 54),
      (h * .9 + .6, 62),
      (knee + .3, 72),
      (knee + .9, 79),
      (ankle + .4, 92),
      (ankle + 1.6, 96.5),
      (ankle + 1.2, 99.6),
      (ankle - ankleW - .6, 99.6),
      (ankle - ankleW, 92),
      (knee - kneeW - .5, 80),
      (knee - kneeW, 72),
      (math.max(.7, f * 1.2), 62),
      (.35, 55.5),
    ]);
    final arms = <Path>[];
    for (final side in const [-1.0, 1.0]) {
      final upper = (male ? 4.4 : 3.7) + 2.4 * f, fore = upper * .78;
      final ei = math.max(s - upper + .4, w + .9), eo = ei + upper * .9;
      final wi = math.max(ei + .6, h + .9), wo = wi + fore * .72;
      arms.add(_curve(mirror: false, side: side, [
            (s - 2.4, hh + 5.3),
            (s + .5, hh + 5.7),
            (s + 1.5, hh + 9),
            (eo + .3, 31),
            (eo, 37),
            (eo + .3, 42),
            (wo, 49),
            (wo + .5, 52.5),
            ((wi + wo) / 2, 56.5),
            (wi - .3, 52.5),
            (wi, 49),
            (ei + .2, 42),
            (ei, 37),
            (ei - .6, 31),
            (c - .6, 27.5),
          ]));
    }
    final cap = Rect.fromCenter(
        center: Offset(cx, hy - .5), width: hw * 2.18, height: hh * 1.1);
    final hairTop = Path.combine(
        PathOperation.difference,
        Path()..addOval(cap),
        Path()
          ..addOval(Rect.fromCenter(
              center: Offset(cx + (male ? .8 : 0), hy + hh * (male ? .2 : .36)),
              width: hw * (male ? 2.3 : 1.75),
              height: hh * (male ? 1.1 : 1.05))));
    final hairBack = male
        ? Path()
        : _curve([
            (0, hy - hh * .62),
            (hw * 1.05, hy - hh * .45),
            (hw * 1.22, hy),
            (hw * 1.3, hh + 3 + 2 * adult),
            (hw * .9, hh + 5.5 + 2.5 * adult),
          ]);
    return (
      head: head,
      trunk: trunk,
      arms: arms,
      hairBack: hairBack,
      hairTop: hairTop
    );
  }

  /// Ears, eyes, brows and mouth.
  void _face(Canvas canvas, double bmi) {
    final child = (1 - (age - 5) / 13).clamp(0.0, 1.0);
    final f = ((bmi - (14 - 2 * child)) / (26 - 4 * child)).clamp(0.0, 1.0);
    final hh = 13.0 * (1 + .18 * child), hw = hh * .37 + .5 * f;
    final hy = hh / 2 + .4;
    final dark = Paint()..color = const Color(0xFF3A2A20);
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx + side * 1.45, hy + .2), width: .9, height: .75),
          dark);
      canvas.drawLine(
          Offset(cx + side * .8, hy - 1.05),
          Offset(cx + side * 2.2, hy - 1.15),
          dark
            ..strokeWidth = .35
            ..strokeCap = StrokeCap.round);
      if (sex == Sex.male) {
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(cx + side * hw, hy + .5), width: 1.2, height: 2.4),
            Paint()..color = Color.lerp(_skin, Colors.black, .08)!);
      }
    }
    canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, hy + 2.6), width: 2.2, height: 1),
        .3,
        2.5,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .35
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFB0685A));
  }

  Path _outline(double bmi) {
    final p = _parts(bmi);
    return [p.hairBack, p.head, ...p.arms]
        .fold(p.trunk, (a, b) => Path.combine(PathOperation.union, a, b));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.height / 103)
      ..translate(0, 2);
    final p = _parts(bmi), male = sex == Sex.male;
    Path all(List<Path> l) =>
        l.reduce((a, b) => Path.combine(PathOperation.union, a, b));
    final skin = all([p.trunk, ...p.arms, p.head]);
    canvas.drawPath(p.hairBack, Paint()..color = _hair);
    canvas.drawPath(skin, Paint()..color = _skin);

    // Clothes follow the body: a top in the zone colour and dark shorts.
    Path within(Path a, double top, double bottom) => Path.combine(
        PathOperation.intersect, a, Path()..addRect(Rect.fromLTRB(0, top, 62, bottom)));
    final neckline = Path()
      ..addOval(Rect.fromCenter(
          center: Offset(cx, male ? 15.5 : 21.5), width: male ? 8 : 7, height: male ? 5 : 4));
    var top = within(p.trunk, 14, 45.5);
    if (male) top = Path.combine(PathOperation.union, top, within(all(p.arms), 14, 29));
    top = Path.combine(PathOperation.difference, top, neckline);
    if (!male) {
      // Shoulders stay bare apart from the straps.
      top = Path.combine(
          PathOperation.difference,
          top,
          Path()
            ..addRect(Rect.fromLTRB(0, 14, 62, 21.5))
            ..fillType = PathFillType.evenOdd);
      for (final side in const [-1.0, 1.0]) {
        top = Path.combine(
            PathOperation.union,
            top,
            within(Path()..addRect(Rect.fromCenter(
                center: Offset(cx + side * 5.2, 18), width: 1.8, height: 8)), 14, 22));
      }
      top = Path.combine(PathOperation.intersect, top, p.trunk);
    }
    canvas.drawPath(top, Paint()..color = color);
    final shorts = Path.combine(
        PathOperation.difference, within(p.trunk, 45, male ? 63 : 58),
        Path()..addRect(Rect.fromLTRB(cx - .4, 56, cx + .4, 70)));
    canvas.drawPath(shorts, Paint()..color = const Color(0xFF3B4A5C));
    canvas.drawPath(p.hairTop, Paint()..color = _hair);
    _face(canvas, bmi);

    // Light from the front: darker towards the edges of every part.
    for (final part in [p.head, p.trunk, ...p.arms]) {
      final b = part.getBounds();
      canvas
        ..save()
        ..clipPath(part)
        ..drawRect(
            b,
            Paint()
              ..shader = const LinearGradient(colors: [
                Color(0x30000000),
                Color(0x00000000),
                Color(0x00000000),
                Color(0x30000000),
              ], stops: [0, .32, .68, 1]).createShader(b))
        ..restore();
    }
    canvas.drawPath(
        _outline(bmi),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .45
          ..color = const Color(0x55000000));

    if (goal == null) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7
      ..color = ink.withValues(alpha: .65);
    for (final m in _outline(goal!).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 3.6) {
        canvas.drawPath(m.extractPath(d, d + 2), line);
      }
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.bmi != bmi ||
      old.sex != sex ||
      old.age != age ||
      old.goal != goal ||
      old.color != color ||
      old.ink != ink;
}

/// Zone name with its icon and colour.
class ZoneChip extends StatelessWidget {
  const ZoneChip(this.result, {super.key});
  final BmiResult result;

  @override
  Widget build(BuildContext context) {
    final c = zoneColor(result.zone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
          color: c.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(zoneIcon(result.zone), color: c, size: 20),
        const SizedBox(width: 8),
        Flexible(
            child: Text(context.l.zone(result.zone, child: result.isChild),
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700))),
      ]),
    );
  }
}
