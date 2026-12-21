import 'package:material_ui/material_ui.dart';

import '../../domain/models/watch_models.dart';

class MoserPalette {
  const MoserPalette({
    required this.accent,
    required this.accent2,
    required this.accentSoft,
    required this.dial0,
    required this.dial1,
    required this.dial2,
  });

  final Color accent;
  final Color accent2;
  final Color accentSoft;
  final Color dial0;
  final Color dial1;
  final Color dial2;

  static const Color bg = Color(0xFF07090F);
  static const Color card = Color(0xFF101623);
  static const Color card2 = Color(0xFF172033);
  static const Color text = Color(0xFFF3F6FB);
  static const Color muted = Color(0xFF9AA7BD);
  static const Color border = Color(0x14FFFFFF);
  static const Color emerald = Color(0xFF34D399);
  static const Color danger = Color(0xFFF87171);
  static const Color warn = Color(0xFFFBBF24);

  static MoserPalette of(MoserFumeTheme theme) {
    return switch (theme) {
      MoserFumeTheme.blue => const MoserPalette(
          accent: Color(0xFF38BDF8),
          accent2: Color(0xFF3B82F6),
          accentSoft: Color(0x2E38BDF8),
          dial0: Color(0xFF42C8FF),
          dial1: Color(0xFF0D4D70),
          dial2: Color(0xFF061E2F),
        ),
      MoserFumeTheme.green => const MoserPalette(
          accent: Color(0xFF34D399),
          accent2: Color(0xFF10B981),
          accentSoft: Color(0x2E34D399),
          dial0: Color(0xFF46E6AE),
          dial1: Color(0xFF0E5A43),
          dial2: Color(0xFF06251C),
        ),
      MoserFumeTheme.red => const MoserPalette(
          accent: Color(0xFFFB7185),
          accent2: Color(0xFFE11D48),
          accentSoft: Color(0x2EFB7185),
          dial0: Color(0xFFFF7A90),
          dial1: Color(0xFF83182B),
          dial2: Color(0xFF2D0711),
        ),
    };
  }
}

ThemeData buildMoserThemeData(MoserFumeTheme fumeTheme) {
  final p = MoserPalette.of(fumeTheme);
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: MoserPalette.bg,
    colorScheme: ColorScheme.dark(
      primary: p.accent,
      secondary: p.accent2,
      surface: MoserPalette.card,
      error: MoserPalette.danger,
    ),
    useMaterial3: true,
    cardTheme: CardThemeData(
      color: MoserPalette.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: MoserPalette.border),
      ),
    ),
  );
}
