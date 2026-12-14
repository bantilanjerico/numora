import 'package:flutter/material.dart';

class NumoraColors {
  static const primary = Color(0xFF4A90D9);
  static const primaryDark = Color(0xFF3A7BC8);
  static const primaryLight = Color(0xFF6BB0E9);
  static const secondary = Color(0xFFFFD93D);
  static const secondaryDark = Color(0xFFFFC800);
  static const success = Color(0xFF4CAF50);
  static const successDark = Color(0xFF388E3C);
  static const challenge = Color(0xFF9B59B6);
  static const danger = Color(0xFFE74C3C);
  static const dangerDark = Color(0xFFC0392B);
  static const background = Color(0xFFF0F8FF);
  static const surface = Colors.white;
  static const surfaceAlt = Color(0xFFF5F9FF);
  static const text = Color(0xFF2C3E50);
  static const textLight = Color(0xFF7F8C8D);
  static const star = Color(0xFFFFD700);
}

class NumoraWorld {
  static const skyTop = Color(0xFF38B6F0);
  static const skyMid = Color(0xFF7FD4F7);
  static const skyLow = Color(0xFFBFEAFB);
  static const skyHorizon = Color(0xFFE6F7E4);
  static const sun = Color(0xFFFFE082);
  static const sunCore = Color(0xFFFFD54F);
  static const cloud = Colors.white;
  static const cloudShade = Color(0xFFE4F2FD);
  static const hillFar = Color(0xFF8BD97C);
  static const hillNear = Color(0xFF63C356);
  static const grass = Color(0xFF4FB84F);
  static const grassDark = Color(0xFF3D9A3F);
  static const sparkle = Color(0xFFFFF59D);
  static const logoYellow = Color(0xFFFFD93D);
  static const logoYellowDark = Color(0xFFE8A800);
  static const ink = Color(0xFF1E3A5F);
  static const mascotBlue = Color(0xFF63B4ED);
  static const mascotBlueDark = Color(0xFF2E7CC0);
  static const mascotBelly = Color(0xFFEAF6FF);
  static const cap = Color(0xFF2B4C7E);
  static const capDark = Color(0xFF1B3257);
  static const capTassel = Color(0xFFFFD93D);
  static const cheek = Color(0xFFFF8FA3);
  static const pencil = Color(0xFFFFC93C);
  static const pencilDark = Color(0xFFE0A21B);
  static const pencilTip = Color(0xFFF3C08A);
}

class NumoraUI {
  static const card = Colors.white;
  static const cardBorder = Color(0xFFDCE7F0);
  static const cardBorderBlue = Color(0xFFBBD9F0);
  static const softFill = Color(0xFFF4F8FB);
  static const tipBg = Color(0xFFFFF6D6);
  static const tipBorder = Color(0xFFFFD93D);
  static const cheerBg = Color(0xFFEAF7EA);
  static const cheerBorder = Color(0xFFBFE8BF);
  static const cheerText = Color(0xFF2F6B33);
  static const text = Color(0xFF1E3A5F);
  static const softText = Color(0xFF5C7A8C);
  static const mutedText = Color(0xFF6B7C8D);
  static const faintText = Color(0xFF8B9AAA);
  static const blue = Color(0xFF5AA9E6);
  static const blueDark = Color(0xFF2E7CC0);
  static const purple = Color(0xFFB77BD6);
  static const purpleDark = Color(0xFF7D3C98);
  static const purpleBorder = Color(0xFFE3D0F0);
  static const green = Color(0xFF4CAF50);
  static const greenDark = Color(0xFF3E9142);
  static const greenSoft = Color(0xFFDFF5E1);
  static const yellow = Color(0xFFFFD93D);
  static const yellowDark = Color(0xFFE8A800);
  static const yellowSoft = Color(0xFFFFF6D6);
  static const orange = Color(0xFFFFA94D);
  static const red = Color(0xFFE74C3C);
  static const redDark = Color(0xFFC0392B);
  static const redSoft = Color(0xFFFDE7E7);
}

class NumoraType {
  static const display = 32.0;
  static const title = 26.0;
  static const heading = 21.0;
  static const body = 17.0;
  static const label = 15.0;
  static const tiny = 14.0;
}

class NumoraGame {
  static const cardRadius = 24.0;
  static const buttonRadius = 22.0;
  static const touch = 56.0;
  static const gap = 12.0;
  static const pad = 18.0;
  static const dim = Color(0x73103050);
}

const numoraCardShadow = [
  BoxShadow(color: Color(0x290F3C63), offset: Offset(0, 7), blurRadius: 14),
];

const numoraBubbleShadow = [
  BoxShadow(color: Color(0x2912406F), offset: Offset(0, 4), blurRadius: 8),
];

ThemeData buildNumoraTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: NumoraUI.blue),
    scaffoldBackgroundColor: NumoraColors.background,
    fontFamily: 'Baloo2',
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Baloo2'),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
    ),
  );
}
