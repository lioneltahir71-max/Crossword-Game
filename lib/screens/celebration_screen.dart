import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import '../state/app_state.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'post_game_screens.dart';
import 'start_screens.dart';

class CelebrationScreen extends StatefulWidget {
  const CelebrationScreen({super.key});
  @override
  State<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<CelebrationScreen> {
  final List<Timer> _t = [];
  final _rand = math.Random();
  final _pfpKey = GlobalKey();
  bool _bright = false, _gifts1 = false, _gifts2 = false, _gifts3 = false, _cake = false, _pfp = false, _actions = false;
  int _lit = 0;
  int _msg = -1;

  static const _messages = [
    'HAPPY BIRTHDAY, ARMAAN!',
    'FROM ALL YOUR X FRIENDS ❤️',
    'Some friendships begin with a random conversation and turn into memories we never want to lose.',
    'This little game was our way of making you feel as special as you make everyone else feel.',
    'Keep smiling, birthday boy!',
  ];

  void _at(int ms, VoidCallback f) => _t.add(Timer(Duration(milliseconds: ms), () {
        if (mounted) f();
      }));

  @override
  void initState() {
    super.initState();
    AudioService.instance.play(null);
    _at(600, () {
      setState(() => _bright = true);
      AudioService.instance.sfx('magic');
    });
    _at(2700, () => setState(() => _gifts1 = true));
    _at(3050, () => setState(() => _gifts2 = true));
    _at(3400, () => setState(() => _gifts3 = true));
    _at(3800, () {
      setState(() => _cake = true);
      AudioService.instance.sfx('reveal');
    });
    for (var i = 1; i <= 5; i++) {
      _at(5200 + i * 180, () => setState(() => _lit = i));
    }
    _at(6200, () {
      setState(() => _pfp = true);
      AudioService.instance.play(Music.celebrate);
      AudioService.instance.sfx('celebrate');
    });
    _at(7000, () {
      final p = centerOf(_pfpKey);
      for (var i = 0; i < 3; i++) {
        _at(i * 400, () => fxKey.currentState?.firework(p + Offset((i - 1) * 110.0, -40.0 + (i % 2) * 60)));
      }
      fxKey.currentState?.rain(n: 160);
    });
    var t = 7600;
    for (var i = 0; i < _messages.length; i++) {
      _at(t, () => setState(() => _msg = i));
      t += i < 2 ? 1100 : 2600;
    }
    _at(t + 300, () => setState(() => _actions = true));
    for (var i = 0; i < 6; i++) {
      _at(8200 + i * 1300, _randomFirework);
    }
  }

  void _randomFirework() {
    final size = MediaQuery.sizeOf(context);
    fxKey.currentState?.firework(Offset(60 + _rand.nextDouble() * (size.width - 120), 80 + _rand.nextDouble() * 200));
  }

  @override
  void dispose() {
    for (final t in _t) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final size = MediaQuery.sizeOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(context, const MenuScreen());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          AnimatedOpacity(opacity: _bright ? 1 : .25, duration: const Duration(seconds: 2), child: Image.asset(Img.bgNight, fit: BoxFit.cover)),
          const AmbientParticles(sparkles: 26, leaves: 0, sparkleColor: Color(0xFFFFE27A)),
          SafeArea(
            child: Column(children: [
              SizedBox(height: 10 * f),
              AnimatedScale(
                scale: _pfp ? 1 : .3,
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                child: AnimatedOpacity(
                  opacity: _pfp ? 1 : 0,
                  duration: const Duration(milliseconds: 500),
                  child: FriendAvatar(key: _pfpKey, asset: Img.armaan, name: 'Armaan', size: math.min(140 * f, size.height * .14)),
                ),
              ),
              SizedBox(height: 10 * f),
              // Message area — short segments, never a big paragraph over the visuals.
              SizedBox(
                height: math.min(130 * f, size.height * .15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: FadeTransition(opacity: a, child: c)),
                    child: _msg < 0 ? const SizedBox() : _messageView(f),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  // Cake always fits the remaining height (small phones included).
                  final cakeW = math.min(size.width * .58, (box.maxHeight - size.height * .06 - 8) * 700 / 760).clamp(60.0, 500.0);
                  return Stack(alignment: Alignment.bottomCenter, children: [
                  AnimatedSlide(
                    offset: _cake ? Offset.zero : const Offset(0, 1.6),
                    duration: const Duration(milliseconds: 1400),
                    curve: Curves.elasticOut,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: size.height * .06),
                      child: SizedBox(
                        width: cakeW,
                        height: cakeW * 760 / 700,
                        child: Stack(clipBehavior: Clip.none, children: [
                          Positioned.fill(child: Image.asset(Img.cake)),
                          for (var i = 0; i < 5; i++)
                            Positioned(
                              left: cakeW * (.255 + i * .1),
                              top: cakeW * 760 / 700 * .13,
                              width: cakeW * .09,
                              child: AnimatedOpacity(opacity: _lit > i ? 1 : 0, duration: const Duration(milliseconds: 300), child: const _Flicker(child: Image(image: AssetImage(Img.flame)))),
                            ),
                        ]),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      _pop(_gifts1, Image.asset(Img.gifts, width: size.width * .3)),
                      _pop(_gifts2, Image.asset(Img.balloons, width: size.width * .17)),
                      _pop(_gifts3, Transform.flip(flipX: true, child: Image.asset(Img.gifts, width: size.width * .27))),
                    ]),
                  ),
                ]);
                }),
              ),
              AnimatedOpacity(
                opacity: _actions ? 1 : 0,
                duration: const Duration(milliseconds: 600),
                child: IgnorePointer(
                  ignoring: !_actions,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    child: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
                      GameButton('MORE FIREWORKS', fontSize: 17 * f, onTap: () {
                        for (var i = 0; i < 6; i++) {
                          _at(i * 260, _randomFirework);
                        }
                        fxKey.currentState?.rain(n: 80);
                      }),
                      GameButton('MY JOURNEY', style: BtnStyle.green, fontSize: 17 * f, onTap: () {
                        if (AppState.instance.journey?.sample ?? false) AppState.instance.journey = null;
                        go(context, AppState.instance.journey != null ? const ResultsScreen() : const MenuScreen());
                      }),
                      GameButton('PLAY AGAIN', style: BtnStyle.green, fontSize: 17 * f, onTap: () {
                        AppState.instance.newGame();
                        go(context, const IntroScreen());
                      }),
                      GameButton('MAIN MENU', style: BtnStyle.red, fontSize: 17 * f, onTap: () => go(context, const MenuScreen())),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const CreditLine(),
              const SizedBox(height: 8),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _messageView(double f) {
    final i = _msg;
    if (i <= 1) {
      return Column(key: const ValueKey('h'), mainAxisAlignment: MainAxisAlignment.center, children: [
        FittedBox(fit: BoxFit.scaleDown, child: OutlinedText(_messages[0], size: 34 * f, stroke: const Color(0xFF8A3A04))),
        if (i == 1) ...[const SizedBox(height: 6), FittedBox(fit: BoxFit.scaleDown, child: OutlinedText(_messages[1], size: 24 * f))],
      ]);
    }
    if (i == 4) {
      return Center(key: const ValueKey(4), child: FittedBox(fit: BoxFit.scaleDown, child: OutlinedText(_messages[4], size: 30 * f, stroke: const Color(0xFF8A3A04))));
    }
    return Center(
      key: ValueKey(i),
      child: Text(_messages[i], textAlign: TextAlign.center, style: body(18 * f, color: C.cream).copyWith(shadows: const [Shadow(blurRadius: 8), Shadow(blurRadius: 2)])),
    );
  }

  Widget _pop(bool show, Widget child) => AnimatedScale(
        scale: show ? 1 : .4,
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        child: AnimatedOpacity(opacity: show ? 1 : 0, duration: const Duration(milliseconds: 300), child: child),
      );
}

class _Flicker extends StatefulWidget {
  final Widget child;
  const _Flicker({required this.child});
  @override
  State<_Flicker> createState() => _FlickerState();
}

class _FlickerState extends State<_Flicker> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 300))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, c) => Transform.scale(scaleX: 1 + _c.value * .08, scaleY: 1 - _c.value * .06, alignment: Alignment.bottomCenter, child: c),
        child: widget.child,
      );
}
