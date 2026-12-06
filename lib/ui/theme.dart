import 'package:flutter/material.dart';

class C {
  static const deep = Color(0xFF10391C);
  static const forest = Color(0xFF245B30);
  static const leaf = Color(0xFF65C52B);
  static const gold = Color(0xFFFFD447);
  static const orange = Color(0xFFFF9A16);
  static const btnShadow = Color(0xFFB94A08);
  static const brown = Color(0xFF7A2E06);
  static const darkBrown = Color(0xFF3A1802);
  static const tile = Color(0xFFFFB89E);
  static const cream = Color(0xFFFFF5D6);
  static const parchment = Color(0xFFF6E2AE);
  static const red = Color(0xFFE8433A);
  static const green = Color(0xFF49B84A);
  static const darkGreen = Color(0xFF16481A);
}

class Img {
  static const bgMenu = 'assets/images/bg_menu.webp';
  static const bgGame = 'assets/images/bg_game.webp';
  static const bgNight = 'assets/images/bg_night.webp';
  static const logo = 'assets/images/logo.webp';
  static const cake = 'assets/images/cake.webp';
  static const flame = 'assets/images/flame.webp';
  static const wand = 'assets/images/wand.webp';
  static const star = 'assets/images/star.webp';
  static const starEmpty = 'assets/images/star_empty.webp';
  static const gem = 'assets/images/gem.webp';
  static const gifts = 'assets/images/gifts.webp';
  static const balloons = 'assets/images/balloons.webp';
  static const armaan = 'assets/pfp/armaan.jpg';
}

/// Responsive scale factor (393dp reference width), clamped for tablets.
double sc(BuildContext c) => (MediaQuery.sizeOf(c).width / 393).clamp(0.82, 1.35);

TextStyle game(double size, {Color color = Colors.white, double? height}) =>
    TextStyle(fontFamily: 'Lilita', fontSize: size, color: color, height: height, letterSpacing: 0.5);

TextStyle body(double size, {Color color = C.darkBrown, FontWeight weight = FontWeight.w800, double height = 1.3}) =>
    TextStyle(fontFamily: 'Nunito', fontSize: size, color: color, fontWeight: weight, height: height);

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Nunito',
      colorScheme: ColorScheme.fromSeed(seedColor: C.leaf, brightness: Brightness.light),
      scaffoldBackgroundColor: const Color(0xFF1E4D25),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: C.orange, selectionColor: Color(0x66FFD447), selectionHandleColor: C.orange),
    );
