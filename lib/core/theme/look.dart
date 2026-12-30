import 'package:flutter/material.dart';

/// Colours and text styles of the V2 design.
class Look {
  const Look._({
    required this.fill,
    required this.green,
    required this.paleGreen,
    required this.bullet,
    required this.ringTrack,
    required this.panel,
    required this.softBlock,
    required this.text,
    required this.body,
    required this.muted,
    required this.line,
    required this.chip,
    required this.red,
    required this.warnText,
    required this.warnIcon,
    required this.warnBackground,
    required this.blue,
    required this.paleBlue,
  });

  static const _light = Look._(
    fill: Color(0xFF17733D),
    green: Color(0xFF17733D),
    paleGreen: Color(0xFFEAF5EC),
    bullet: Color(0xFF2E9E57),
    ringTrack: Color(0xFFDDEBDF),
    panel: Color(0xFFFFFFFF),
    softBlock: Color(0xFFF4F8F4),
    text: Color(0xFF14261B),
    body: Color(0xFF3A4B40),
    muted: Color(0xFF56665B),
    line: Color(0xFFE1E9E2),
    chip: Color(0xFFEEF3EE),
    red: Color(0xFFB3261E),
    warnText: Color(0xFF6E3500),
    warnIcon: Color(0xFFA65200),
    warnBackground: Color(0xFFFFF4E5),
    blue: Color(0xFF1558A8),
    paleBlue: Color(0xFFE7F0FB),
  );

  static const _dark = Look._(
    fill: Color(0xFF1D8247),
    green: Color(0xFF7ED3A0),
    paleGreen: Color(0xFF1E3427),
    bullet: Color(0xFF7ED3A0),
    ringTrack: Color(0xFF2F4437),
    panel: Color(0xFF12201A),
    softBlock: Color(0xFF1A2C21),
    text: Color(0xFFEAF3EC),
    body: Color(0xFFC9D7CD),
    muted: Color(0xFFA5B8AB),
    line: Color(0xFF2F4437),
    chip: Color(0xFF22352A),
    red: Color(0xFFFF9C92),
    warnText: Color(0xFFFFD9A8),
    warnIcon: Color(0xFFFFB55C),
    warnBackground: Color(0xFF3A2A14),
    blue: Color(0xFF9CC4FF),
    paleBlue: Color(0xFF1B2C42),
  );

  static Look of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static const font = 'Figtree';

  /// Button that deletes something, in both themes.
  static const deleteFill = Color(0xFFB3261E);

  /// Behind photos, in both themes.
  static const photoBackground = Color(0xFF26352A);

  /// [fill] is for solid buttons with white text, [green] for text and icons.
  final Color fill, green;
  final Color paleGreen, bullet, ringTrack, panel, softBlock, text, body;
  final Color muted,
      line,
      chip,
      red,
      warnText,
      warnIcon,
      warnBackground,
      blue,
      paleBlue;

  static ThemeData theme(Brightness brightness) {
    final look = brightness == Brightness.dark ? _dark : _light;
    return ThemeData(
      brightness: brightness,
      fontFamily: font,
      colorScheme:
          ColorScheme.fromSeed(seedColor: _light.fill, brightness: brightness)
              .copyWith(
                  primary: look.green,
                  surface: look.panel,
                  onSurface: look.text),
      scaffoldBackgroundColor: look.panel,
    );
  }

  TextStyle title(double size) => TextStyle(
      fontFamily: font,
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1.12,
      letterSpacing: size * -.02,
      color: text);
  TextStyle get section => TextStyle(
      fontFamily: font,
      fontSize: 21,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: -.2,
      color: text);
  TextStyle get rowTitle => TextStyle(
      fontFamily: font,
      fontSize: 17,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: text);
  TextStyle get bodyText =>
      TextStyle(fontFamily: font, fontSize: 16, height: 1.45, color: body);
  TextStyle small([double size = 15]) =>
      TextStyle(fontFamily: font, fontSize: size, height: 1.4, color: muted);
}

/// Colour of the boxes drawn on a photo. Leaf blight and leaf scald were not
/// chosen in the design yet.
Color markColor(String diseaseId) => switch (diseaseId) {
      'rice_blast' => const Color(0xFFFF5A4F),
      'brown_spot' => const Color(0xFFFFB020),
      'bacterial_leaf_blight' => const Color(0xFF4DA3FF),
      'leaf_scald' => const Color(0xFFC77DFF),
      _ => const Color(0xFFFF5A4F),
    };
