import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../services/audio_service.dart';
import '../state/app_state.dart';
import '../ui/board.dart';
import '../ui/keyboard.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'post_game_screens.dart';
import 'start_screens.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  final s = AppState.instance;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  late final AnimationController _spark = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  final Map<String, double> _sparkDelay = {};
  final Map<String, GlobalKey> _tileKeys = {};
  final _boardKey = GlobalKey();
  Set<String> _wrong = {};
  bool _busy = false;
  bool _popupOpen = false;
  bool _appActive = true;
  bool _victory = false;
  Timer? _clock;
  final List<_FloatLabel> _floats = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final k in s.cw.cells.keys) {
      _tileKeys[k] = GlobalKey();
    }
    // Mutate directly (no notifyListeners during route build).
    if (s.session.completed) s.session = GameSession();
    if (s.locked(s.selWord.cells[s.session.cur.clamp(0, s.selWord.cells.length - 1)])) {
      s.session.cur = s.nextFree(s.session.sel, 0);
    }
    AudioService.instance.play(Music.game);
    // Decode every friend's photo up front so the reveal popup shows it instantly.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final q in kQuestions) {
        precacheImage(AssetImage(q.pfpAsset), context);
      }
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_appActive && !_popupOpen && !_victory && !s.session.completed) {
        s.session.time += 1;
        if (s.session.time.round() % 5 == 0) s.saveGame();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _pulse.dispose();
    _spark.dispose();
    s.saveGame();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _appActive) return;
    _appActive = active;
    if (!active) {
      s.saveGame();
      _pulse.stop();
    } else {
      _pulse.repeat(reverse: true);
      if (!_popupOpen && !_victory && !s.session.completed) _openPause();
    }
  }

  // ------------------------------------------------------------- input
  void _onKey(String ch) {
    if (_busy || _victory) return;
    AudioService.instance.sfx('key');
    AudioService.instance.haptic();
    _handle(s.typeLetter(ch));
  }

  void _onDelete() {
    if (_busy || _victory) return;
    AudioService.instance.sfx('key');
    s.backspace();
  }

  void _handle(InputOutcome out) {
    if (out.kind == InputKind.wrong) {
      _onWrong(out.ids.first);
    } else if (out.kind == InputKind.solved) {
      _onSolved(out.ids);
    }
  }

  void _onWrong(int id) {
    _busy = true;
    AudioService.instance.sfx('wrong');
    AudioService.instance.haptic(true);
    setState(() => _wrong = s.cw.words[id]!.cells.toSet());
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() => _wrong = {});
      s.applyWrong(id);
      _busy = false;
    });
  }

  Future<void> _onSolved(List<int> ids) async {
    _busy = true;
    _spark.duration = const Duration(milliseconds: 1400);
    AudioService.instance.sfx('correct');
    AudioService.instance.haptic(true);
    final cells = s.cw.words[ids.last]!.cells;
    _sparkDelay.clear();
    for (var i = 0; i < cells.length; i++) {
      _sparkDelay[cells[i]] = i * .06;
    }
    _spark.forward(from: 0);
    final mid = centerOf(_tileKeys[cells[cells.length ~/ 2]]!);
    fxKey.currentState?.burst(mid, n: 40, spread: .7);
    _addFloat('+${AppConfig.pointsPerAnswer * ids.length}', mid);
    Future.delayed(const Duration(milliseconds: 300), () => AudioService.instance.sfx('reward'));
    await Future.delayed(const Duration(milliseconds: 900));
    for (final id in ids) {
      if (!mounted) return;
      await _showReveal(id);
    }
    if (!mounted) return;
    _busy = false;
    if (s.allSolved) {
      _onVictory();
    } else {
      s.advanceToUnsolved();
    }
  }

  void _addFloat(String text, Offset globalPos) {
    final box = context.findRenderObject() as RenderBox?;
    final local = box?.globalToLocal(globalPos) ?? globalPos;
    final f = _FloatLabel(text, local, UniqueKey());
    setState(() => _floats.add(f));
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => _floats.remove(f));
    });
  }

  Future<void> _showReveal(int id) async {
    final q = questionById(id);
    final avatarKey = GlobalKey();
    AudioService.instance.sfx('reveal');
    _popupOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 250), () => fxKey.currentState?.burst(centerOf(avatarKey), n: 50));
    });
    await showGamePopup(context, (ctx) {
      final f = sc(ctx);
      return Panel(
        title: 'YOU GOT IT!',
        goldTitle: true,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FriendAvatar(key: avatarKey, asset: q.pfpAsset, name: q.name, size: 112 * f),
          const SizedBox(height: 10),
          FittedBox(fit: BoxFit.scaleDown, child: OutlinedText('IT WAS ${q.name.toUpperCase()}!', size: 36 * f, fill: C.red, stroke: Colors.white)),
          const SizedBox(height: 10),
          _QuestionBox(q.text),
          const SizedBox(height: 10),
          Row(mainAxisSize: MainAxisSize.min, children: [Image.asset(Img.gem, width: 28), const SizedBox(width: 6), Text('+${AppConfig.pointsPerAnswer}', style: game(28, color: const Color(0xFF2E8A1E)))]),
          const SizedBox(height: 12),
          GameButton('CONTINUE', fontSize: 24 * f, onTap: () => Navigator.pop(ctx)),
        ]),
      );
    });
    _popupOpen = false;
  }

  void _onVictory() {
    s.completeGame();
    AudioService.instance.play(null);
    AudioService.instance.sfx('victory');
    final keys = s.cw.cells.keys.toList()..sort((a, b) => (s.cw.cells[a]!.r + s.cw.cells[a]!.c).compareTo(s.cw.cells[b]!.r + s.cw.cells[b]!.c));
    _sparkDelay.clear();
    for (var i = 0; i < keys.length; i++) {
      _sparkDelay[keys[i]] = i * .012;
    }
    _spark.duration = const Duration(milliseconds: 2400);
    _spark.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 600), () {
      fxKey.currentState?.rain(n: 160);
      fxKey.currentState?.burst(centerOf(_boardKey), n: 90, spread: 1.3);
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _victory = true);
    });
  }

  // ------------------------------------------------------------- hint
  Future<void> _openHint() async {
    if (_busy || _victory) return;
    if (s.eligibleHintCells(s.session.sel).isEmpty) {
      if (s.isSolved(s.session.sel)) {
        showSuccessToast(context, 'ALREADY SOLVED', 'Pick an unsolved question for a hint.', success: false);
      } else if (s.hintUsed(s.session.sel)) {
        showSuccessToast(context, 'HINT ALREADY USED', 'Only 1 hint per question.\nTry another question!', success: false);
      } else {
        showSuccessToast(context, 'NO HINTS HERE', 'All letters are already filled.', success: false);
      }
      return;
    }
    _popupOpen = true;
    final q = questionById(s.session.sel);
    final answer = await showGamePopup<String>(context, (ctx) => _HintPopup(question: q.text, hintsLeft: s.hintsLeft));
    _popupOpen = false;
    if (answer == null || answer.trim().isEmpty || !mounted) return;
    final res = s.useHint(answer);
    if (res == null) return;
    final (key, out) = res;
    AudioService.instance.sfx('magic');
    _sparkDelay
      ..clear()
      ..[key] = 0;
    _spark.duration = const Duration(milliseconds: 1000);
    _spark.forward(from: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) => fxKey.currentState?.burst(centerOf(_tileKeys[key]!), n: 24, spread: .5));
    if (out.kind == InputKind.solved) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) _onSolved(out.ids);
    }
  }

  // ------------------------------------------------------------- pause
  Future<void> _openPause() async {
    if (_popupOpen) return;
    _popupOpen = true;
    s.saveGame();
    final r = await showGamePopup<String>(context, (ctx) => const _PausePopup());
    _popupOpen = false;
    if (!mounted) return;
    if (r == 'restart') {
      if (await confirmPopup(context, 'RESTART?', 'All letters, score and hints of this round will be cleared.')) {
        s.newGame();
        if (mounted) go(context, const GameScreen());
      }
    } else if (r == 'menu') {
      s.saveGame();
      go(context, const MenuScreen());
    }
  }

  double _sparkFor(String k) {
    final d = _sparkDelay[k];
    if (d == null || !_spark.isAnimating) return 0;
    final t = ((_spark.value - d) / .35).clamp(0.0, 1.0);
    return math.sin(t * math.pi) * .9;
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_victory) _openPause();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: ScreenBg(
          image: Img.bgGame,
          particles: false,
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => Stack(children: [
              Column(children: [
                _TopBar(onMenu: _openPause, onHint: _openHint, hintEnabled: s.eligibleHintCells(s.session.sel).isNotEmpty, hintUsedHere: s.hintUsed(s.session.sel), hintsLeft: s.hintsLeft, solved: s.session.solved.length, score: s.session.score),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_pulse, _spark]),
                      builder: (_, __) => CrosswordBoard(
                        key: _boardKey,
                        state: s,
                        wrongCells: _wrong,
                        pulse: _pulse.value,
                        tileKeys: _tileKeys,
                        sparkle: {for (final k in _sparkDelay.keys) k: _sparkFor(k)},
                        onTap: (k) {
                          if (_busy || _victory) return;
                          AudioService.instance.sfx('key');
                          s.tapCell(k);
                        },
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: !_victory,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: _QuestionBanner(
                  number: s.session.sel,
                  text: questionById(s.session.sel).text,
                  solvedName: s.isSolved(s.session.sel) ? questionById(s.session.sel).name : null,
                  onPrev: () {
                    if (_busy) return;
                    AudioService.instance.sfx('click');
                    s.moveQuestion(-1);
                  },
                  onNext: () {
                    if (_busy) return;
                    AudioService.instance.sfx('click');
                    s.moveQuestion(1);
                  },
                  ),
                ),
                Visibility(visible: !_victory, maintainSize: true, maintainAnimation: true, maintainState: true, child: GameKeyboard(onKey: _onKey, onDelete: _onDelete)),
              ]),
              for (final fl in _floats)
                Positioned(
                  key: fl.key,
                  left: fl.pos.dx - 60,
                  top: fl.pos.dy - 30,
                  width: 120,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOut,
                      builder: (_, v, c) => Transform.translate(offset: Offset(0, -110 * v), child: Opacity(opacity: (1 - v).clamp(0, 1), child: Transform.scale(scale: v < .2 ? .6 + v * 3 : 1.2 - v * .2, child: c))),
                      child: OutlinedText(fl.text, size: 34 * f, fill: const Color(0xFFFFE45A), stroke: const Color(0xFF8A3A04)),
                    ),
                  ),
                ),
              if (_victory) _VictoryOverlay(score: s.session.score, stars: s.journey?.stats.stars ?? 1, onResults: () => go(context, const ResultsScreen())),
            ]),
          ),
        ),
      ),
    );
  }
}

class _FloatLabel {
  final String text;
  final Offset pos;
  final Key key;
  _FloatLabel(this.text, this.pos, this.key);
}

// ------------------------------------------------------------- top bar
class _TopBar extends StatelessWidget {
  final VoidCallback onMenu, onHint;
  final bool hintEnabled, hintUsedHere;
  final int solved, score, hintsLeft;
  const _TopBar({required this.onMenu, required this.onHint, required this.hintEnabled, required this.hintUsedHere, required this.hintsLeft, required this.solved, required this.score});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(12, top + 8, 12, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5DBB55), Color(0xFF3F9A3E), Color(0xFF2F7F31)]),
        border: Border(bottom: BorderSide(color: C.darkGreen, width: 3)),
        boxShadow: [BoxShadow(color: Color(0xFF1E5A22), offset: Offset(0, 5)), BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, 9))],
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        const Positioned(left: -22, top: -10, child: Leaf(width: 56, angle: .5)),
        const Positioned(right: -22, top: -10, child: Leaf(width: 56, angle: 2.6)),
        Row(children: [
          SquareButton(semantic: 'Pause menu', size: 56, icon: glyph('menu'), onTap: onMenu),
          const SizedBox(width: 14),
          _HintWand(onTap: onHint, enabled: hintEnabled, usedHere: hintUsedHere, left: hintsLeft),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              _Pill(icon: Img.star, text: '$solved/${kQuestions.length}'),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(end: score.toDouble()),
                duration: const Duration(milliseconds: 600),
                builder: (_, v, __) => _Pill(icon: Img.gem, text: '${v.round()}'),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }
}

/// Highlighted magic-wand hint button: glowing pulse, "HINT" label and a
/// badge with hints left (1 per question, 11 total).
class _HintWand extends StatefulWidget {
  final VoidCallback onTap;
  final bool enabled, usedHere;
  final int left;
  const _HintWand({required this.onTap, required this.enabled, required this.usedHere, required this.left});
  @override
  State<_HintWand> createState() => _HintWandState();
}

class _HintWandState extends State<_HintWand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.enabled;
    return Semantics(
      button: true,
      label: 'Magic hint wand, ${widget.left} hints left',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final v = on ? Curves.easeInOut.transform(_c.value) : 0.0;
            return SizedBox(
              width: 84,
              height: 66,
              child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                if (on)
                  Container(
                    width: 58 + 10 * v,
                    height: 58 + 10 * v,
                    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: const Color(0xFFFFE27A).withOpacity(.35 + .35 * v), blurRadius: 14 + 10 * v, spreadRadius: 2 + 4 * v)]),
                  ),
                Positioned(
                  top: -4,
                  child: Transform.rotate(
                    angle: on ? (v - .5) * .25 : 0,
                    child: Opacity(opacity: on ? 1 : .45, child: Image.asset(Img.wand, width: 58, height: 58)),
                  ),
                ),
                Positioned(
                  bottom: -6,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 1, 8, 2),
                    decoration: BoxDecoration(
                      color: on ? const Color(0xFFE8433A) : const Color(0xFF6B6B6B),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 2))],
                    ),
                    child: Text(widget.usedHere ? 'USED' : 'HINT', style: game(12)),
                  ),
                ),
                Positioned(
                  right: 2,
                  top: -6,
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: C.deep, border: Border.all(color: C.gold, width: 2)),
                    child: Text('${widget.left}', style: game(12, color: C.gold)),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String icon, text;
  const _Pill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 78),
        padding: const EdgeInsets.fromLTRB(6, 3, 12, 4),
        decoration: BoxDecoration(color: const Color(0xAA0E3D12), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white24, width: 2)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Image.asset(icon, width: 22), const SizedBox(width: 6), Text(text, style: game(18))]),
      );
}

// ------------------------------------------------------------- question banner
class _QuestionBanner extends StatelessWidget {
  final int number;
  final String text;
  final String? solvedName;
  final VoidCallback onPrev, onNext;
  const _QuestionBanner({required this.number, required this.text, this.solvedName, required this.onPrev, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final maxH = MediaQuery.sizeOf(context).height * .2;
    return Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 88, maxHeight: math.max(88, maxH)),
        padding: const EdgeInsets.fromLTRB(60, 16, 60, 12),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFA126), Color(0xFFFF8A12), Color(0xFFEE6A06)]),
          border: Border(top: BorderSide(color: Color(0xFFFFC255), width: 4), bottom: BorderSide(color: C.btnShadow, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, -6))],
        ),
        child: Center(
          child: SingleChildScrollView(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(text, key: ValueKey(number), textAlign: TextAlign.center, style: body(17 * f, color: C.darkBrown, height: 1.25)),
            ),
          ),
        ),
      ),
      Positioned(left: 8, top: 0, bottom: 0, child: Center(child: _Arrow(left: true, onTap: onPrev))),
      Positioned(right: 8, top: 0, bottom: 0, child: Center(child: _Arrow(left: false, onTap: onNext))),
      const Positioned(left: -14, top: -16, child: Leaf(width: 46, angle: -.7)),
      const Positioned(right: -14, top: -16, child: Leaf(width: 46, angle: 3.8)),
      Positioned(
        top: -14,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 80),
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 3),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5DBB55), Color(0xFF2F7F31)]),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: C.darkGreen, width: 2),
            boxShadow: const [BoxShadow(color: C.darkGreen, offset: Offset(0, 3))],
          ),
          child: Text(solvedName == null ? 'QUESTION ${two(number)}' : 'QUESTION ${two(number)} — ${solvedName!.toUpperCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: game(15)),
        ),
      ),
    ]);
  }
}

class _Arrow extends StatefulWidget {
  final bool left;
  final VoidCallback onTap;
  const _Arrow({required this.left, required this.onTap});
  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.left ? 'Previous question' : 'Next question',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) {
            setState(() => _down = false);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _down ? .86 : 1,
            duration: const Duration(milliseconds: 80),
            child: SizedBox(width: 46, height: 52, child: CustomPaint(painter: _ArrowPainter(widget.left))),
          ),
        ),
      );
}

class _ArrowPainter extends CustomPainter {
  final bool left;
  _ArrowPainter(this.left);
  @override
  void paint(Canvas c, Size s) {
    final p = left
        ? (Path()..moveTo(40, 4)..lineTo(6, 26)..lineTo(40, 48)..quadraticBezierTo(44, 26, 40, 4))
        : (Path()..moveTo(6, 4)..lineTo(40, 26)..lineTo(6, 48)..quadraticBezierTo(2, 26, 6, 4));
    c.drawPath(p.shift(const Offset(0, 3)), Paint()..color = const Color(0xFFA3410A));
    c.drawPath(p, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF27A), Color(0xFFFFB21F)]).createShader(Offset.zero & s));
    c.drawPath(p, Paint()..color = const Color(0xFFA3410A)..style = PaintingStyle.stroke..strokeWidth = 3..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) => old.left != left;
}

class _QuestionBox extends StatelessWidget {
  final String text;
  const _QuestionBox(this.text);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .22),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xFFFFE9B5), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE0A84A), width: 2)),
        child: SingleChildScrollView(child: Text(text, textAlign: TextAlign.center, style: body(16, color: const Color(0xFF5A2A06)))),
      );
}

// ------------------------------------------------------------- hint popup
class _HintPopup extends StatefulWidget {
  final String question;
  final int hintsLeft;
  const _HintPopup({required this.question, required this.hintsLeft});
  @override
  State<_HintPopup> createState() => _HintPopupState();
}

class _HintPopupState extends State<_HintPopup> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return SingleChildScrollView(
      child: Panel(
        title: 'NEED A LITTLE MAGIC?',
        goldTitle: true,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.asset(Img.wand, width: 74),
          const SizedBox(height: 6),
          _QuestionBox(widget.question),
          const SizedBox(height: 8),
          Text('Answer the question to unlock a letter!', textAlign: TextAlign.center, style: body(14, color: const Color(0xFF8A5A2A))),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 3, 10, 4),
            decoration: BoxDecoration(color: C.deep, borderRadius: BorderRadius.circular(10)),
            child: Text('1 hint per question  •  ${widget.hintsLeft} of 11 left', style: body(12, color: C.gold)),
          ),
          const SizedBox(height: 8),
          ParchmentField(controller: _c, hint: 'Type your answer...', minLines: 3, maxLines: 5, onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
            GameButton('CANCEL', style: BtnStyle.green, fontSize: 18 * f, onTap: () => Navigator.pop(context)),
            GameButton('UNLOCK HINT', fontSize: 22 * f, onTap: _c.text.trim().isEmpty ? null : () => Navigator.pop(context, _c.text)),
          ]),
        ]),
      ),
    );
  }
}

class ParchmentField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int minLines;
  final int? maxLines;
  final ValueChanged<String>? onChanged;
  final bool expands;
  const ParchmentField({super.key, required this.controller, required this.hint, this.minLines = 3, this.maxLines, this.onChanged, this.expands = false});
  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        minLines: expands ? null : minLines,
        maxLines: expands ? null : maxLines,
        expands: expands,
        textAlignVertical: TextAlignVertical.top,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        scrollPadding: const EdgeInsets.only(bottom: 140),
        style: body(17, weight: FontWeight.w700),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: body(16, color: const Color(0xFFB08A5A), weight: FontWeight.w700),
          filled: true,
          fillColor: const Color(0xFFFFFBEA),
          contentPadding: const EdgeInsets.all(14),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD9A44A), width: 3)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.orange, width: 3)),
        ),
      );
}

// ------------------------------------------------------------- pause popup
class _PausePopup extends StatefulWidget {
  const _PausePopup();
  @override
  State<_PausePopup> createState() => _PausePopupState();
}

class _PausePopupState extends State<_PausePopup> {
  final s = AppState.instance;
  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return Panel(
      title: 'GAME PAUSED',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SquareButton(semantic: 'Sound', off: !s.sound, icon: glyph('sound'), onTap: () => setState(() {
                s.sound = !s.sound;
                s.saveSettings();
              })),
          const SizedBox(width: 16),
          SquareButton(semantic: 'Music', off: !s.music, icon: glyph('music'), onTap: () => setState(() {
                s.music = !s.music;
                s.saveSettings();
                AudioService.instance.refresh();
              })),
        ]),
        const SizedBox(height: 18),
        GameButton('RESUME', width: 230 * f, fontSize: 24 * f, onTap: () => Navigator.pop(context)),
        const SizedBox(height: 14),
        GameButton('RESTART', width: 230 * f, fontSize: 24 * f, style: BtnStyle.green, onTap: () => Navigator.pop(context, 'restart')),
        const SizedBox(height: 14),
        GameButton('MAIN MENU', width: 230 * f, fontSize: 24 * f, style: BtnStyle.red, onTap: () => Navigator.pop(context, 'menu')),
      ]),
    );
  }
}

// ------------------------------------------------------------- victory
class _VictoryOverlay extends StatelessWidget {
  final int score, stars;
  final VoidCallback onResults;
  const _VictoryOverlay({required this.score, required this.stars, required this.onResults});
  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xCC000000)], stops: [.25, .6])),
        child: SafeArea(
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Stars(count: stars, size: 64 * f),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: OutlinedText('PUZZLE COMPLETE!', size: 44 * f, stroke: const Color(0xFF8A3A04))),
            FittedBox(fit: BoxFit.scaleDown, child: OutlinedText('YOU DID IT, ARMAAN!', size: 30 * f)),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: score.toDouble()),
              duration: const Duration(milliseconds: 1000),
              builder: (_, v, __) => OutlinedText('${v.round()}', size: 64 * f, fill: const Color(0xFFFFE45A), stroke: const Color(0xFF8A3A04)),
            ),
            const SizedBox(height: 18),
            GameButton('VIEW RESULTS', fontSize: 26 * f, onTap: onResults),
            SizedBox(height: MediaQuery.sizeOf(context).height * .08),
          ]),
        ),
      ),
    );
  }
}
