import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../services/audio_service.dart';
import '../state/app_state.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'celebration_screen.dart';
import 'game_screen.dart';
import 'post_game_screens.dart';

// ================================================================ SPLASH
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _cached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cached) return;
    _cached = true;
    // Warm up all friend photos + big art so popups never wait for decoding.
    for (final a in [Img.armaan, Img.bgGame, Img.wand, Img.star, ...kQuestions.map((q) => q.pfpAsset)]) {
      precacheImage(AssetImage(a), context);
    }
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2300), () {
      if (mounted) go(context, const MenuScreen());
    });
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return Scaffold(
      body: ScreenBg(
        image: Img.bgMenu,
        child: SafeArea(
          child: Column(children: [
            SizedBox(height: MediaQuery.sizeOf(context).height * .14),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.elasticOut,
              builder: (_, v, c) => Transform.scale(scale: .2 + .8 * v, child: Opacity(opacity: v.clamp(0, 1), child: c)),
              child: const ShineLogo(widthFactor: .86),
            ),
            SizedBox(height: 8 * f),
            const SubtitleRibbon(),
            SizedBox(height: 40 * f),
            const LoaderDots(),
            const Spacer(),
            const CreditLine(),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }
}

/// Logo with a golden shine sweeping across it.
class ShineLogo extends StatefulWidget {
  final double widthFactor;
  const ShineLogo({super.key, this.widthFactor = .88});
  @override
  State<ShineLogo> createState() => _ShineLogoState();
}

class _ShineLogoState extends State<ShineLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = math.min(MediaQuery.sizeOf(context).width * widget.widthFactor, 460.0);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = (_c.value * 2.5 - .6);
        return Transform.translate(
          offset: Offset(0, math.sin(_c.value * math.pi * 2) * 3),
          child: ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment(-1 + t * 2 - .3, -.4),
              end: Alignment(-1 + t * 2 + .3, .4),
              colors: [Colors.white.withOpacity(0), Colors.white.withOpacity(.55), Colors.white.withOpacity(0)],
            ).createShader(r),
            child: child,
          ),
        );
      },
      child: Image.asset(Img.logo, width: w),
    );
  }
}

class SubtitleRibbon extends StatelessWidget {
  final double size;
  const SubtitleRibbon({super.key, this.size = 20});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE5352B), Color(0xFF8E1410)]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF5E0B08), width: 3),
          boxShadow: const [BoxShadow(color: Color(0xFF4A0806), offset: Offset(0, 5))],
        ),
        child: Text("ARMAAN'S BIRTHDAY SPECIAL", style: game(size * sc(context))),
      );
}

class LoaderDots extends StatefulWidget {
  const LoaderDots({super.key});
  @override
  State<LoaderDots> createState() => _LoaderDotsState();
}

class _LoaderDotsState extends State<LoaderDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final y = -12.0 * math.max(0.0, math.sin((_c.value - i * .15) * math.pi * 2));
            return Transform.translate(
              offset: Offset(0, y),
              child: Container(margin: const EdgeInsets.symmetric(horizontal: 5), width: 16, height: 16, decoration: const BoxDecoration(color: C.gold, shape: BoxShape.circle, boxShadow: [BoxShadow(color: C.btnShadow, offset: Offset(0, 3))])),
            );
          }),
        ),
      );
}

// ================================================================ MENU
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final s = AppState.instance;

  @override
  void initState() {
    super.initState();
    AudioService.instance.play(Music.menu);
  }

  void _play() {
    if (s.session.hasProgress) {
      go(context, const GameScreen());
    } else {
      s.newGame();
      go(context, const IntroScreen());
    }
  }

  Future<void> _newGame() async {
    if (await confirmPopup(context, 'NEW GAME?', 'Your current progress will be reset. Your completed journey stays safe.')) {
      s.newGame();
      if (mounted) go(context, const IntroScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return Scaffold(
      body: ScreenBg(
        image: Img.bgMenu,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => Stack(children: [
              Column(children: [
                SizedBox(height: 26 * f),
                const ShineLogo(),
                const SubtitleRibbon(size: 17),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        GameButton(s.session.hasProgress ? 'CONTINUE' : 'PLAY', fontSize: 40 * f, leaves: true, padding: EdgeInsets.fromLTRB(52 * f, 16, 52 * f, 20), onTap: _play),
                        if (s.session.hasProgress) ...[SizedBox(height: 18 * f), GameButton('NEW GAME', style: BtnStyle.green, fontSize: 19, onTap: _newGame)],
                        if (s.journey != null) ...[SizedBox(height: 14 * f), GameButton('MY JOURNEY', style: BtnStyle.red, fontSize: 19, onTap: () => go(context, const ResultsScreen()))],
                        if (s.best > 0) ...[SizedBox(height: 14 * f), _BestBadge(best: s.best)],
                      ]),
                    ),
                  ),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  SquareButton(semantic: 'Sound', off: !s.sound, icon: glyph('sound'), onTap: () {
                    s.sound = !s.sound;
                    s.saveSettings();
                  }),
                  SizedBox(width: 18 * f),
                  SquareButton(semantic: 'Music', off: !s.music, icon: glyph('music'), onTap: () {
                    s.music = !s.music;
                    s.saveSettings();
                    AudioService.instance.refresh();
                  }),
                  SizedBox(width: 18 * f),
                  SquareButton(semantic: 'How to play', icon: glyph('help'), onTap: () => go(context, const TutorialScreen(returnToMenu: true))),
                ]),
                SizedBox(height: 18 * f),
                const CreditLine(),
                const SizedBox(height: 8),
              ]),
              if (kDebugMode)
                Positioned(
                  top: 6,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => showDebugShortcuts(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8), border: Border.all(color: C.gold)),
                      child: Text('DEBUG PREVIEW', style: body(11, color: Colors.white)),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _BestBadge extends StatelessWidget {
  final int best;
  const _BestBadge({required this.best});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 5, 16, 6),
        decoration: BoxDecoration(color: Colors.black.withOpacity(.35), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24, width: 2)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Image.asset(Img.gem, width: 22), const SizedBox(width: 8), Text('BEST $best', style: game(18))]),
      );
}

/// DEBUG-ONLY shortcuts with clearly labeled sample data. Never shown in release builds.
void showDebugShortcuts(BuildContext context) {
  if (!kDebugMode) return;
  final s = AppState.instance;
  void jump(Widget w, {bool sample = true}) {
    Navigator.pop(context);
    if (sample) s.journey = s.sampleJourney();
    go(context, w);
  }

  showGamePopup(context, (ctx) => Panel(
        title: 'DEBUG PREVIEW',
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Development only. Uses SAMPLE data (not saved).', textAlign: TextAlign.center, style: body(14)),
          const SizedBox(height: 12),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 10, children: [
            GameButton('10/11 SOLVED', style: BtnStyle.green, fontSize: 16, onTap: () {
              Navigator.pop(ctx);
              s.newGame();
              for (final w in s.cw.words.values.take(10)) {
                s.session.solved.add(w.id);
                for (final k in w.cells) {
                  s.session.entries[k] = s.cw.cells[k]!.ch;
                }
                s.session.score += 100;
              }
              s.session.sel = 11;
              s.session.cur = 0;
              go(context, const GameScreen());
            }),
            GameButton('RESULTS', style: BtnStyle.green, fontSize: 16, onTap: () => jump(const ResultsScreen())),
            GameButton('PUZZLE', style: BtnStyle.green, fontSize: 16, onTap: () => jump(const PuzzleJourneyScreen())),
            GameButton('HINTS', style: BtnStyle.green, fontSize: 16, onTap: () => jump(const HintJourneyScreen())),
            GameButton('EXPERIENCE', style: BtnStyle.green, fontSize: 16, onTap: () => jump(const ExperienceScreen())),
            GameButton('SHARE', style: BtnStyle.green, fontSize: 16, onTap: () => jump(const ShareHubScreen())),
            GameButton('SURPRISE', style: BtnStyle.red, fontSize: 16, onTap: () => jump(const CelebrationScreen())),
            GameButton('CLOSE', fontSize: 16, onTap: () => Navigator.pop(ctx)),
          ]),
        ]),
      ));
}

// ================================================================ INTRO
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  int _shown = 0;
  bool _btn = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    const delays = [600, 1500, 2600, 3200, 3800, 4700];
    for (var i = 0; i < delays.length; i++) {
      _timers.add(Timer(Duration(milliseconds: delays[i]), () {
        if (!mounted) return;
        setState(() => _shown = i + 1);
        if (i == 0 || i == 4) AudioService.instance.sfx('reveal');
      }));
    }
    _timers.add(Timer(const Duration(milliseconds: 5300), () {
      if (mounted) setState(() => _btn = true);
    }));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  Widget _line(int i, Widget w) => AnimatedOpacity(
        opacity: _shown > i ? 1 : 0,
        duration: const Duration(milliseconds: 500),
        child: AnimatedSlide(offset: _shown > i ? Offset.zero : const Offset(0, .4), duration: const Duration(milliseconds: 500), curve: Curves.easeOutBack, child: w),
      );

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final h = MediaQuery.sizeOf(context).height;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(context, const MenuScreen());
      },
      child: Scaffold(
        body: ScreenBg(
          image: Img.bgMenu,
          dim: true,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: h * .06),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (_, v, c) => Transform.scale(scale: v, child: c),
                child: Stack(clipBehavior: Clip.none, children: [
                  FriendAvatar(asset: Img.armaan, name: 'Armaan', size: math.min(200 * f, h * .24)),
                  Positioned(left: -14, top: 8, child: Image.asset(Img.star, width: 44)),
                  Positioned(right: -10, bottom: 14, child: Image.asset(Img.star, width: 36)),
                ]),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      _line(0, OutlinedText('HEY, ARMAAN!', size: 42 * f, stroke: const Color(0xFF8A3A04))),
                      const SizedBox(height: 6),
                      _line(1, Text('Your friends have something for you...', textAlign: TextAlign.center, style: body(18 * f, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 6)]))),
                      SizedBox(height: 14 * f),
                      _line(2, OutlinedText('11 FRIENDS.', size: 34 * f)),
                      _line(3, OutlinedText('11 QUESTIONS.', size: 34 * f)),
                      _line(4, OutlinedText('ONE CHALLENGE.', size: 38 * f, stroke: const Color(0xFF8A3A04))),
                      const SizedBox(height: 8),
                      _line(5, Text('Think you know who asked them?', textAlign: TextAlign.center, style: body(18 * f, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 6)]))),
                    ]),
                  ),
                ),
              ),
              Image.asset(Img.gifts, width: MediaQuery.sizeOf(context).width * .55),
              SizedBox(height: 8 * f),
              AnimatedOpacity(
                opacity: _btn ? 1 : 0,
                duration: const Duration(milliseconds: 500),
                child: IgnorePointer(
                  ignoring: !_btn,
                  child: GameButton("LET'S FIND OUT", fontSize: 26 * f, onTap: () {
                    go(context, AppState.instance.tutorialDone ? const GameScreen() : const TutorialScreen());
                  }),
                ),
              ),
              SizedBox(height: 26 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

// ================================================================ TUTORIAL
class TutorialScreen extends StatefulWidget {
  final bool returnToMenu;
  const TutorialScreen({super.key, this.returnToMenu = false});
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  static const steps = [
    ('Tap a crossword word', 'The selected word turns gold, the active box turns red.'),
    ('Read the question', '“Who in your friend circle knows you the best?”'),
    ('Guess which friend asked it', 'Guess the FRIEND, not the answer!'),
    ('Type their name', 'Use the green keyboard. Correct name = +100 points!'),
    ('Stuck? Tap the magic wand', 'Answer the friend’s question in your own words → 1 letter of the name is revealed.'),
    ('Hint rules', '1 hint per question • 11 hints in total. Use them wisely!'),
  ];
  int _step = 0;
  int _typed = 0;
  bool _revealed = false;
  final List<Timer> _anim = [];

  @override
  void initState() {
    super.initState();
    AudioService.instance.play(Music.game);
    _enter();
  }

  void _clear() {
    for (final t in _anim) {
      t.cancel();
    }
    _anim.clear();
  }

  /// Plays the small demo animation for the current step (no auto-advance).
  void _enter() {
    _clear();
    setState(() {
      _typed = 0;
      _revealed = false;
    });
    if (_step == 3) {
      for (var i = 1; i <= 4; i++) {
        _anim.add(Timer(Duration(milliseconds: 450 * i), () {
          if (!mounted) return;
          setState(() => _typed = i);
          AudioService.instance.sfx(i == 4 ? 'correct' : 'key');
        }));
      }
    }
    if (_step == 4 || _step == 5) {
      _anim.add(Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        setState(() => _revealed = true);
        AudioService.instance.sfx('magic');
      }));
    }
  }

  void _go(int d) {
    final n = _step + d;
    if (n < 0) return;
    if (n >= steps.length) return _finish();
    setState(() => _step = n);
    _enter();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void _finish() {
    final s = AppState.instance;
    s.tutorialDone = true;
    s.saveSettings();
    go(context, widget.returnToMenu ? const MenuScreen() : const GameScreen());
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final last = _step == steps.length - 1;
    final (title, sub) = steps[_step];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(context, const MenuScreen());
      },
      child: Scaffold(
        body: ScreenBg(
          image: Img.bgGame,
          particles: false,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: 14 * f),
              Row(children: [
                const SizedBox(width: 16),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: OutlinedText('HOW TO PLAY', size: 32 * f))),
                GameButton('SKIP', style: BtnStyle.ghost, fontSize: 16, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), onTap: _finish),
                const SizedBox(width: 16),
              ]),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Panel(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        _MiniBoard(step: _step, typed: _typed, revealed: _revealed),
                        if (_step >= 4) ...[const SizedBox(height: 10), _HintDemo(step: _step, revealed: _revealed)],
                        const SizedBox(height: 14),
                        Text('${_step + 1}. $title', textAlign: TextAlign.center, style: game(23 * f, color: C.brown)),
                        const SizedBox(height: 6),
                        Text(sub, textAlign: TextAlign.center, style: body(15 * f, color: const Color(0xFF5A2A06))),
                        const SizedBox(height: 12),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(steps.length, (i) => AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.all(4), width: i == _step ? 15 : 11, height: i == _step ? 15 : 11, decoration: BoxDecoration(shape: BoxShape.circle, color: i == _step ? C.orange : const Color(0xFFD9B675))))),
                        const SizedBox(height: 12),
                        Transform.rotate(
                          angle: -.03,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                            decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Color(0xFF7A120C), offset: Offset(0, 4))]),
                            child: Text('Guess the friend, not the answer!', textAlign: TextAlign.center, style: game(18 * f)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Opacity(
                  opacity: _step > 0 ? 1 : .4,
                  child: GameButton('BACK', style: BtnStyle.green, fontSize: 22 * f, onTap: _step > 0 ? () => _go(-1) : null),
                ),
                const SizedBox(width: 14),
                GameButton(last ? "LET'S PLAY" : 'NEXT', fontSize: 26 * f, onTap: () => _go(1)),
              ]),
              SizedBox(height: 26 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Mini picture of the hint popup + rule badge used in tutorial steps 5-6.
class _HintDemo extends StatelessWidget {
  final int step;
  final bool revealed;
  const _HintDemo({required this.step, required this.revealed});
  @override
  Widget build(BuildContext context) {
    if (step == 5) {
      return Wrap(alignment: WrapAlignment.center, spacing: 4, runSpacing: 4, children: [
        for (var i = 0; i < 11; i++)
          AnimatedOpacity(
            duration: Duration(milliseconds: 200 + i * 60),
            opacity: revealed ? 1 : .25,
            child: Image.asset(Img.wand, width: 26),
          ),
      ]);
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFFFE9B5), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE0A84A), width: 2)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Image.asset(Img.wand, width: 38),
        const SizedBox(width: 8),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('NEED A LITTLE MAGIC?', style: game(14, color: C.brown)),
            Text(revealed ? 'Answered ✓  →  letter unlocked!' : 'Type your answer → UNLOCK HINT', style: body(12, color: const Color(0xFF5A2A06))),
          ]),
        ),
      ]),
    );
  }
}

class _MiniBoard extends StatelessWidget {
  final int step;
  final int typed;
  final bool revealed;
  const _MiniBoard({required this.step, required this.typed, this.revealed = false});

  @override
  Widget build(BuildContext context) {
    const t = 44.0, g = 4.0;
    // Across word R-I-A-A at row 1; a down word crosses at col 1.
    const cells = [(0, 1), (1, 0), (1, 1), (1, 2), (1, 3), (2, 1)];
    const across = [(1, 0), (1, 1), (1, 2), (1, 3)];
    const letters = ['R', 'I', 'A', 'A'];
    final done = step == 3 && typed >= 4;
    Offset pointer;
    switch (step) {
      case 0:
        pointer = const Offset(34, 62);
      case 1:
        pointer = const Offset(160, 110);
      case 2:
        pointer = const Offset(90, 110);
      case 3:
        pointer = Offset(34 + (typed.clamp(0, 3)) * (t + g), 62);
      default:
        pointer = const Offset(148, -4);
    }
    return SizedBox(
      width: 4 * (t + g) + 20,
      height: 3 * (t + g) + 20,
      child: Stack(clipBehavior: Clip.none, children: [
        for (final (r, c) in cells)
          Positioned(
            left: c * (t + g) + 10,
            top: r * (t + g) + 4,
            child: Builder(builder: (_) {
              final ai = across.indexOf((r, c));
              final inAcross = ai >= 0;
              var letter = '';
              if (step == 3 && inAcross && ai < typed) letter = letters[ai];
              if (step >= 4 && ai == 3 && revealed) letter = 'A';
              final st = done && inAcross
                  ? _St.ok
                  : inAcross && ((step >= 1 && step <= 3 && ai == (step == 3 ? typed.clamp(0, 3) : 0)) || (step == 0 && ai == 0))
                      ? _St.act
                      : inAcross
                          ? _St.sel
                          : _St.empty;
              return _MiniTile(size: t, letter: letter, st: st, hint: step >= 4 && ai == 3 && revealed);
            }),
          ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutBack,
          left: pointer.dx,
          top: pointer.dy,
          child: step >= 4 ? Image.asset(Img.wand, width: 54) : const _Pointer(),
        ),
      ]),
    );
  }
}

enum _St { empty, sel, act, ok }

class _MiniTile extends StatelessWidget {
  final double size;
  final String letter;
  final _St st;
  final bool hint;
  const _MiniTile({required this.size, required this.letter, required this.st, this.hint = false});
  @override
  Widget build(BuildContext context) {
    final cols = switch (st) {
      _St.empty => const [Color(0xFFFFD3C2), Color(0xFFFFAE92)],
      _St.sel => const [Color(0xFFFFE45A), Color(0xFFFF9F16)],
      _St.act => const [Color(0xFFFF7A6A), Color(0xFFD0322E)],
      _St.ok => const [Color(0xFF8EE07A), Color(0xFF3BA436)],
    };
    return Stack(clipBehavior: Clip.none, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .17),
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cols),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.3), offset: const Offset(0, 4))],
        ),
        child: Text(letter, style: game(size * .6, color: st == _St.empty || st == _St.sel ? C.brown : Colors.white)),
      ),
      if (hint) Positioned(right: -6, top: -8, child: Image.asset(Img.star, width: 20)),
    ]);
  }
}

class _Pointer extends StatelessWidget {
  const _Pointer();
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(40, 44), painter: _PointerPainter());
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(12, 2)
      ..quadraticBezierTo(17, 2, 17, 7)
      ..lineTo(17, 20)
      ..quadraticBezierTo(30, 18, 34, 26)
      ..lineTo(34, 34)
      ..quadraticBezierTo(33, 43, 22, 43)
      ..lineTo(16, 43)
      ..quadraticBezierTo(10, 43, 6, 36)
      ..lineTo(1, 27)
      ..quadraticBezierTo(0, 22, 6, 23)
      ..lineTo(7, 24)
      ..lineTo(7, 7)
      ..quadraticBezierTo(7, 2, 12, 2)
      ..close();
    c.drawPath(p.shift(const Offset(0, 3)), Paint()..color = Colors.black38);
    c.drawPath(p, Paint()..color = Colors.white);
    c.drawPath(p, Paint()..color = C.darkBrown..style = PaintingStyle.stroke..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
