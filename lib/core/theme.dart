import 'package:material_ui/material_ui.dart';

import 'bmi.dart';

ThemeData buildTheme(Brightness b) {
  final scheme =
      ColorScheme.fromSeed(
      seedColor: const Color(0xFF1C4F91),
      brightness: b,
      primary: b == Brightness.light ? const Color(0xFF1C4F91) : null);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surfaceContainerLow,
    appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLow, scrolledUnderElevation: 0),
    cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: b == Brightness.light
            ? scheme.surfaceContainerLowest
            : scheme.surfaceContainerHigh,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(64, 52), shape: shape)),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none)),
  );
}

/// Status colours. Always shown together with the zone name.
Color zoneColor(BmiZone z) => switch (z) {
      BmiZone.severeThin || BmiZone.obese1 => const Color(0xFFF18A59),
      BmiZone.thin || BmiZone.overweight => const Color(0xFFFBB315),
      BmiZone.normal => const Color(0xFF0AAC23),
      BmiZone.obese2 => const Color(0xFFDC3C3D),
      BmiZone.obese3 => const Color(0xFFA8242F),
    };

IconData zoneIcon(BmiZone z) => switch (z) {
      BmiZone.normal => Icons.check_circle,
      BmiZone.severeThin || BmiZone.thin => Icons.arrow_circle_down,
      _ => Icons.arrow_circle_up,
    };

const medColors = [
  Color(0xFF2A78D6),
  Color(0xFF0B8F87),
  Color(0xFF7A5AD1),
  Color(0xFFD14D8B),
  Color(0xFFD9632B),
  Color(0xFF5F7480),
];
