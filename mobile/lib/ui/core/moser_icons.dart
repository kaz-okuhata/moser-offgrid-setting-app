import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Option C Hybrid Custom SVG icon set (Fine Horology UI + Playful Duotone Moods, zero emojis).
class MoserIcon extends StatelessWidget {
  const MoserIcon(
    this.svgBody, {
    super.key,
    this.size = 18,
    this.color,
    this.fillColor,
  });

  final String svgBody;
  final double size;
  final Color? color;
  final Color? fillColor;

  String _colorHex(Color c) {
    final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  @override
  Widget build(BuildContext context) {
    final stroke = _colorHex(color ?? Colors.white);
    final fill = fillColor != null ? _colorHex(fillColor!) : 'none';
    final raw = svgBody
        .replaceAll('CURRENT_STROKE', stroke)
        .replaceAll('ACCENT_FILL', fill);
    return SvgPicture.string(raw, width: size, height: size);
  }
}

abstract final class MoserSvgs {
  static const heart =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21s-7.5-4.7-9.5-9.2C1.1 8.5 3.1 5 6.8 5c2 0 3.7 1 5.2 2.7C13.5 6 15.2 5 17.2 5c3.7 0 5.7 3.5 4.3 6.8C19.5 16.3 12 21 12 21z"/></svg>';

  static const globe =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3.6 9h16.8M3.6 15h16.8M12 3a13 13 0 0 1 0 18M12 3a13 13 0 0 0 0 18"/></svg>';

  static const ble =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M6.5 6.5l11 11L12 22V2l5.5 4.5-11 11"/></svg>';

  static const refresh =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 0 0-15.5-6.3L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 15.5 6.3L21 16"/><path d="M16 16h5v5"/></svg>';

  static const clock =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>';

  static const quickTab =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="13" r="8" fill="ACCENT_FILL" fill-opacity="0.22"/><path d="M12 9v4l2.8 1.8M9 2h6M12 2v3"/></svg>';

  static const alarmTab =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M18 16v-5a6 6 0 1 0-12 0v5l-2 2h16l-2-2Z" fill="ACCENT_FILL" fill-opacity="0.22"/><path d="M9.5 20a2.5 2.5 0 0 0 5 0"/></svg>';

  static const gmtTab =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9" fill="ACCENT_FILL" fill-opacity="0.22"/><path d="M3.5 9h17M3.5 15h17M12 3a12 12 0 0 1 0 18M12 3a12 12 0 0 0 0 18"/></svg>';

  static const settingsTab =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3.2" fill="ACCENT_FILL" fill-opacity="0.25"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33h.01a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82v.01a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1Z"/></svg>';

  static const spark =
      '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.25" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2l2.4 7.2L22 12l-7.6 2.8L12 22l-2.4-7.2L2 12l7.6-2.8L12 2Z"/></svg>';

  static const pin =
      '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.25" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21s-6-5.4-6-10a6 6 0 1 1 12 0c0 4.6-6 10-6 10Z"/><circle cx="12" cy="11" r="2.2"/></svg>';

  static const sun =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="12" r="4"/><path d="M12 3v2M12 19v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M3 12h2M19 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>';

  static const moon =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M20 14.5A8.5 8.5 0 1 1 9.5 4a6.8 6.8 0 0 0 10.5 10.5Z"/></svg>';

  static const sound =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M11 5L6 9H3v6h3l5 4V5Z"/><path d="M15.5 8.5a5 5 0 0 1 0 7M18.5 6a8.5 8.5 0 0 1 0 12"/></svg>';

  static const key =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><circle cx="8" cy="14" r="4" fill="ACCENT_FILL" fill-opacity="0.22"/><path d="M11 11l8-8M16 6l2 2M19 3l2 2"/></svg>';

  static const warn =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3L2 20h20L12 3Z"/><path d="M12 9v5M12 17h.01"/></svg>';

  static const power =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M18.36 6.64a9 9 0 1 1-12.73 0"/><line x1="12" y1="2" x2="12" y2="12"/></svg>';

  static const mic =
      '<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT_STROKE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3" fill="ACCENT_FILL" fill-opacity="0.22"/><path d="M5 10a7 7 0 0 0 14 0"/><line x1="12" y1="17" x2="12" y2="22"/><line x1="8" y1="22" x2="16" y2="22"/></svg>';

  static const List<String> moods = [
    // 0: Quick Break (cup)
    '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.22" stroke="CURRENT_STROKE" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 9h10v6a4 4 0 0 1-4 4H9a4 4 0 0 1-4-4V9Z"/><path d="M15 10h2.5a2.5 2.5 0 0 1 0 5H15"/><path d="M8 5c0-1 .8-1.5.8-2.5M12 5c0-1 .8-1.5.8-2.5"/></svg>',
    // 1: Cooking / Prep (flame)
    '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.22" stroke="CURRENT_STROKE" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3c2.5 3 5 5.5 5 9a5 5 0 1 1-10 0c0-1.8.8-3.6 2-5 .2 1.8 1.5 2.5 2 2.5-.5-2 0-4.5 1-6.5Z"/></svg>',
    // 2: Power Nap (bolt)
    '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.22" stroke="CURRENT_STROKE" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M13 2L4 14h7l-1 8 9-12h-7l1-8Z"/></svg>',
    // 3: Focus Session (target)
    '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.22" stroke="CURRENT_STROKE" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="4"/><circle cx="12" cy="12" r="1.2" fill="CURRENT_STROKE"/></svg>',
    // 4: Deep Work (rocket)
    '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.22" stroke="CURRENT_STROKE" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3c4 2 6 6 6 11l-3 2-3-2-3 2-3-2c0-5 2-9 6-11Z"/><circle cx="12" cy="10" r="1.6" fill="CURRENT_STROKE"/><path d="M10 19l2 3 2-3"/></svg>',
    // 5: Long Timer (moon)
    '<svg viewBox="0 0 24 24" fill="ACCENT_FILL" fill-opacity="0.22" stroke="CURRENT_STROKE" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 14.5A8.5 8.5 0 1 1 9.5 4a6.8 6.8 0 0 0 10.5 10.5Z"/></svg>',
  ];
}
