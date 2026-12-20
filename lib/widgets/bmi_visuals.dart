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

  /// Silhouette in a 62 x 100 box.
  Path _body(double bmi) {
    final child = (1 - (age - 5) / 13).clamp(0.0, 1.0);
    // A healthy child's BMI is lower than an adult's, so shift the scale.
    final f = ((bmi - (14 - 2 * child)) / (26 - 4 * child)).clamp(0.0, 1.0);
    final male = sex == Sex.male;
    final curvy = male ? 0.0 : 1 - child;
    final shoulder = 12.5 - 2 * curvy - 1.5 * child + 4 * f;
    final chest = 10.8 - 1.2 * curvy - child + 5.5 * f;
    final waist = 8.8 - 1.8 * curvy + 11 * f;
    final hip = 9.3 + 1.6 * curvy - child + 7.5 * f;
    const cx = 31.0;
    final head = 6.3 + 2.2 * child + .7 * f;
    final headY = head + 1.5;
    final neck = 2.3 + 1.4 * f;

    var body = Path();
    void add(Path q) => body = Path.combine(PathOperation.union, body, q);
    add(Path()
      ..addOval(Rect.fromCenter(
          center: Offset(cx, headY), width: head * 1.85, height: head * 2.1)));
    if (!male) {
      add(Path()
        ..addOval(Rect.fromCenter(
            center: Offset(cx, headY + 1),
            width: head * 2.35,
            height: head * 2.2)));
    }
    add(Path()..addRect(Rect.fromLTRB(cx - neck, headY, cx + neck, 23)));
    add(Path()
      ..moveTo(cx - neck, 20)
      ..quadraticBezierTo(cx - shoulder, 20.5, cx - shoulder, 25)
      ..cubicTo(cx - chest, 31, cx - waist, 35, cx - waist, 42)
      ..cubicTo(cx - waist, 47, cx - hip, 49, cx - hip, 56)
      ..lineTo(cx + hip, 56)
      ..cubicTo(cx + hip, 49, cx + waist, 47, cx + waist, 42)
      ..cubicTo(cx + waist, 35, cx + chest, 31, cx + shoulder, 25)
      ..quadraticBezierTo(cx + shoulder, 20.5, cx + neck, 20)
      ..close());
    for (final side in const [-1.0, 1.0]) {
      double x(double v) => cx + side * v;
      // Leg
      add(Path()
        ..moveTo(x(hip), 55)
        ..quadraticBezierTo(x(hip), 74, x(hip / 2 + 2.6 + f), 95)
        ..quadraticBezierTo(x(hip / 2 + .5), 99, x(hip / 2 - 2 - f), 95)
        ..quadraticBezierTo(x(hip * .15), 74, x(.5), 58)
        ..lineTo(x(0), 50)
        ..close());
      // Arm
      final hand = math.max(shoulder + 4, waist + 4.5), w = 2.3 + 1.4 * f;
      add(Path()
        ..moveTo(x(shoulder - 4), 21.2)
        ..quadraticBezierTo(x(shoulder + 1.5), 21.5, x(shoulder + 1.2 + f), 28)
        ..quadraticBezierTo(x(hand + w * .7), 40, x(hand + w * .7), 52)
        ..quadraticBezierTo(x(hand), 56, x(hand - w * .7), 52)
        ..quadraticBezierTo(x(hand - w), 40, x(shoulder - 2.5), 30)
        ..close());
    }
    return body;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / 100);
    final fill = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(color, Colors.white, .25)!, color]);
    canvas.drawPath(
        _body(bmi),
        Paint()
          ..shader = fill.createShader(const Rect.fromLTWH(0, 0, 62, 100)));
    if (goal == null) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7
      ..color = ink.withValues(alpha: .65);
    for (final m in _body(goal!).computeMetrics()) {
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
