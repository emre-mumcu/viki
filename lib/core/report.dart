import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'bmi.dart';
import 'l10n.dart';
import 'models.dart';

const _navy = 0xFF12294B, _blue = 0xFF1C4F91, _ink = 0xFF1B2430;
const _grey = 0xFF5B6675, _line = 0xFFD9E1EB, _green = 0xFFDDF3E0;

/// Lays out the report for the doctor as drawing commands for `Pdf.kt`:
/// A4 pages of 595 x 842 points with real text.
List<List<Object>> buildReport(Person p, L10n l,
    {required String Function(DateTime) date,
    required String Function(int minutes) time}) {
  final r = _Report('${l.reportNote} ${l.disclaimer}');
  final now = DateTime.now(), today = dayOf(now);
  final from = addDays(today, -92);
  final profile = p.profile, bmi = p.bmi;

  r.header(
      l.reportTitle,
      [
        if (p.name.isNotEmpty) p.name,
        if (profile != null) ...[
          '${profile.sex == Sex.male ? l.male : l.female}, ${date(profile.birth)}',
          l.bodyHeight(profile.heightCm),
        ],
        date(today),
      ].join('  ·  '));

  if (bmi != null) {
    r.title(l.weight);
    r.row(l.weight, '${l.mass(p.currentKg!)} (${date(p.weights.last.day)})');
    r.row(l.bmi, '${l.num(bmi.bmi)} (${l.zone(bmi.zone, child: bmi.isChild)})');
    if (bmi.percentile != null) r.row(l.percentile, l.num(bmi.percentile!));
    if (profile!.goalKg != null) r.row(l.goal, l.mass(profile.goalKg!));
    final recent = [
      for (final w in p.weights)
        if (!w.day.isBefore(from)) w
    ];
    if (recent.length > 1) {
      r.chart(
          [for (final w in recent) (w.day, l.toMass(w.kg))],
          l.toMass(bmi.healthyKgMin(profile.heightCm)),
          l.toMass(bmi.healthyKgMax(profile.heightCm)),
          l,
          date);
    }
  }

  if (p.meds.isNotEmpty) {
    r.title(l.tabMeds);
    for (final m in p.meds) {
      var taken = 0, planned = 0, asNeeded = 0;
      // Today is still open, so it does not count.
      for (var i = 1; i <= 30; i++) {
        final day = addDays(today, -i);
        final n = p.takenAsNeeded(day, m).length, due = m.timesOn(day).length;
        taken += math.min(n, due);
        planned += due;
        if (due == 0) asNeeded += n;
      }
      r.row(
          m.name,
          [
            l.describe(m, date: date, time: time),
            if (planned > 0)
              '${l.adherence}: ${l.percent(taken / planned * 100)} ($taken/$planned)'
            else if (asNeeded > 0)
              l.takenIn30Days(asNeeded),
          ].join('\n'));
    }
  }

  for (final kind in VitalKind.values) {
    final list = [
      for (final v in p.vitals.reversed)
        if (v.kind == kind && !v.at.isBefore(from)) v
    ];
    if (list.isEmpty) continue;
    r.title(l.vital(kind));
    if (list.length > 1) {
      double mean(double Function(Vital) f) =>
          list.map(f).reduce((a, b) => a + b) / list.length;
      r.row(
          '${l.average} (${list.length})',
          l.vitalValue(Vital(kind, now, mean((v) => v.a),
              kind == VitalKind.pressure ? mean((v) => v.b ?? 0) : null)));
    }
    for (final v in list.take(20)) {
      r.row(
          '${date(v.at)}  ${time(v.at.hour * 60 + v.at.minute)}',
          [
            l.vitalValue(v),
            if (v.c != null) '${l.pulse}: ${l.num(v.c!, 0)}'
          ].join('  ·  '));
    }
  }
  return r.finish();
}

class _Report {
  _Report(this.note) {
    _newPage();
  }
  final String note;
  final pages = <List<Object>>[];
  double _y = 0;

  static const _left = 40.0, _right = 555.0, _bottom = 780.0, _value = 190.0;

  void _newPage() {
    pages.add([]);
    _y = 48;
  }

  void _need(double height) {
    if (_y + height > _bottom) _newPage();
  }

  void _text(double x, double y, String s,
          {double size = 10,
          int color = _ink,
          bool bold = false,
          int align = 0}) =>
      pages.last.add(['t', x, y, size, color, bold, align, s]);

  /// Breaks text into lines; Android draws the PDF with the same font.
  static List<String> _wrap(String s, double width, double size) {
    final out = <String>[];
    for (final part in s.split('\n')) {
      final tp = TextPainter(
          text: TextSpan(
              text: part, style: TextStyle(fontSize: size, fontFamily: 'Roboto')),
          textDirection: TextDirection.ltr)
        ..layout(maxWidth: width * .95);
      var at = 0;
      while (at < part.length) {
        final end = tp.getLineBoundary(TextPosition(offset: at)).end;
        if (end <= at) break;
        out.add(part.substring(at, end).trim());
        at = end;
        while (at < part.length && part[at] == ' ') {
          at++;
        }
      }
      tp.dispose();
    }
    return out;
  }

  void header(String title, String sub) {
    pages.last.add(['r', 0, 0, 595, 92, 0, _navy]);
    _text(_left, 44, title, size: 22, color: 0xFFFFFFFF, bold: true);
    _text(_left, 68, sub, size: 11, color: 0xFFEAF0F8);
    _text(_right, 44, 'Viki', size: 14, color: 0xFF9FC1EA, bold: true, align: 2);
    _y = 116;
  }

  void title(String s) {
    _need(60);
    _y += 14;
    _text(_left, _y, s, size: 14, color: _blue, bold: true);
    _y += 8;
    pages.last.add(['l', 1, _line, _left, _y, _right, _y]);
    _y += 18;
  }

  void row(String label, String value) {
    final a = _wrap(label, _value - _left - 12, 10);
    final b = _wrap(value, _right - _value, 10);
    final lines = math.max(a.length, b.length);
    _need(lines * 14);
    for (var i = 0; i < lines; i++) {
      if (i < a.length) _text(_left, _y, a[i], bold: true);
      if (i < b.length) _text(_value, _y, b[i]);
      _y += 14;
    }
    _y += 4;
  }

  void chart(List<(DateTime, double)> points, double bandLo, double bandHi,
      L10n l, String Function(DateTime) date) {
    const height = 130.0, left = _left + 34;
    _need(height + 50);
    final top = _y + 4, bottom = top + height;
    final values = points.map((p) => p.$2);
    final min = (values.reduce(math.min) - 1).floorToDouble();
    final max = (values.reduce(math.max) + 1).ceilToDouble();
    final first = epochDay(points.first.$1);
    final days = math.max(1, epochDay(points.last.$1) - first);
    double y(double v) => bottom - (v - min) / (max - min) * height;
    double x(DateTime d) =>
        left + (epochDay(d) - first) / days * (_right - left);
    final lo = math.max(bandLo, min), hi = math.min(bandHi, max);
    if (hi > lo) {
      pages.last.add(['r', left, y(hi), _right, y(lo), 0, _green]);
      _text((left + _right) / 2, bottom + 14, l.healthyRange,
          size: 8, color: 0xFF2E7D3A, align: 1);
    }
    for (final v in [min, (min + max) / 2, max]) {
      pages.last.add(['l', .7, _line, left, y(v), _right, y(v)]);
      _text(left - 6, y(v) + 3, l.num(v), size: 8, color: _grey, align: 2);
    }
    pages.last.add([
      'l',
      1.8,
      _blue,
      for (final (d, v) in points) ...[x(d), y(v)]
    ]);
    _text(left, bottom + 14, date(points.first.$1), size: 8, color: _grey);
    _text(_right, bottom + 14, date(points.last.$1),
        size: 8, color: _grey, align: 2);
    _y = bottom + 30;
  }

  List<List<Object>> finish() {
    final lines = _wrap(note, _right - _left, 8);
    for (final (i, page) in pages.indexed) {
      for (final (j, s) in lines.indexed) {
        page.add(['t', _left, 800 + j * 10, 8, _grey, false, 0, s]);
      }
      page.add(
          ['t', _right, 832, 8, _grey, false, 2, '${i + 1}/${pages.length}']);
    }
    return pages;
  }
}
