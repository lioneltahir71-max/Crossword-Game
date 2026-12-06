import 'package:flutter/material.dart';

/// Fade navigation that replaces the whole stack (game-style screen flow).
void go(BuildContext context, Widget screen) {
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ),
    (_) => false,
  );
}
