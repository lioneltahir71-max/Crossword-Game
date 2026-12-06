import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../export/posters.dart';
import '../services/audio_service.dart';
import '../services/native_service.dart';
import '../state/app_state.dart';
import '../ui/board.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'celebration_screen.dart';
import 'game_screen.dart' show ParchmentField;
import 'start_screens.dart';

// ================================================================ saving / sharing helpers
Future<bool> savePoster(BuildContext context, PosterKind k, {bool silent = false}) async {
  final j = AppState.instance.journey;
  if (j == null) return false;
  Poster? p;
  try {
    p = await PosterRenderer.render(k, j);
    await NativeService.saveToGallery(p.png, k.fileName);
    if (!silent) {
      AudioService.instance.sfx('saved');
      if (context.mounted) showSuccessToast(context, 'IMAGE SAVED!', 'Saved to your gallery.');
    }
    return true;
  } catch (e) {
    if (!silent && context.mounted) await _saveError(context, k, p);
    return false;
  }
}

Future<void> _saveError(BuildContext context, PosterKind k, Poster? p) async {
  final r = await showGamePopup<String>(context, (ctx) => Panel(
        title: 'SAVE FAILED',
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('The image could not be saved to your gallery. Your poster is still ready — try again or share it instead.', textAlign: TextAlign.center, style: body(15)),
          const SizedBox(height: 16),
          Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
            GameButton('RETRY', fontSize: 18, onTap: () => Navigator.pop(ctx, 'retry')),
            if (p != null) GameButton('SHARE', style: BtnStyle.green, fontSize: 18, onTap: () => Navigator.pop(ctx, 'share')),
            GameButton('CLOSE', style: BtnStyle.red, fontSize: 18, onTap: () => Navigator.pop(ctx)),
          ]),
        ]),
      ));
  if (!context.mounted) return;
  if (r == 'retry') await savePoster(context, k);
  if (r == 'share' && p != null) await NativeService.sharePngs({k.fileName: p.png});
}

Future<void> showPosterPreview(BuildContext context, PosterKind k) async {
  final j = AppState.instance.journey;
  if (j == null) return;
  await showGamePopup(context, (ctx) {
    final f = sc(ctx);
    return Panel(
      title: k.title,
      goldTitle: true,
      child: FutureBuilder<Poster>(
        future: PosterRenderer.render(k, j),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Could not create the image.\n${snap.error}', textAlign: TextAlign.center, style: body(14)),
              const SizedBox(height: 12),
              GameButton('CLOSE', style: BtnStyle.red, fontSize: 18, onTap: () => Navigator.pop(ctx)),
            ]);
          }
          if (!snap.hasData) return const SizedBox(height: 240, child: Center(child: LoaderDotsSmall()));
          final p = snap.data!;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: p.height > p.width * 2
                    ? SingleChildScrollView(child: Image.memory(p.png, fit: BoxFit.fitWidth))
                    : Image.memory(p.png, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 8),
            Text('${k.fileName} • ${p.width}×${p.height} PNG', textAlign: TextAlign.center, style: body(12, color: const Color(0xFF8A5A2A))),
            if (k == PosterKind.puzzle && p.splitAt != null) ...[
              const SizedBox(height: 8),
              GameButton('SAVE AS 2 PARTS (FOR X)', style: BtnStyle.green, fontSize: 15 * f, onTap: () => _saveSplit(ctx, p)),
            ],
            const SizedBox(height: 12),
            Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
              GameButton('SAVE IMAGE', style: BtnStyle.green, fontSize: 18 * f, onTap: () => savePoster(ctx, k)),
              GameButton('SHARE', fontSize: 18 * f, onTap: () => NativeService.sharePngs({k.fileName: p.png}, text: AppState.instance.tweet ?? AppState.instance.tweetText())),
              GameButton('CLOSE', style: BtnStyle.red, fontSize: 18 * f, onTap: () => Navigator.pop(ctx)),
            ]),
          ]);
        },
      ),
    );
  });
}

Future<void> _saveSplit(BuildContext context, Poster p) async {
  try {
    final a = await PosterRenderer.crop(p, 0, p.splitAt!);
    final b = await PosterRenderer.crop(p, p.splitAt!, p.height);
    await NativeService.saveToGallery(a, 'who_asked_that_armaan_completed_puzzle_part1.png');
    await NativeService.saveToGallery(b, 'who_asked_that_armaan_completed_puzzle_part2.png');
    AudioService.instance.sfx('saved');
    if (context.mounted) showSuccessToast(context, '2 IMAGES SAVED!', 'Part 1: crossword\nPart 2: questions');
  } catch (_) {
    if (context.mounted) showSuccessToast(context, 'SAVE FAILED', 'Please try again.', success: false);
  }
}

class LoaderDotsSmall extends StatelessWidget {
  const LoaderDotsSmall({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(width: 44, height: 44, child: CircularProgressIndicator(color: C.orange, strokeWidth: 5));
}

/// Back button on post-game screens returns to the main menu (journey is kept).
Widget _backToMenu(BuildContext context, Widget child) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(context, const MenuScreen());
      },
      child: child,
    );

Widget _title(BuildContext context, String t, {double size = 36}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: FittedBox(fit: BoxFit.scaleDown, child: OutlinedText(t, size: size * sc(context), stroke: const Color(0xFF8A3A04))),
    );

// ================================================================ RESULTS
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});
  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _scoreKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    AudioService.instance.play(Music.menu);
    if (AppState.instance.journey == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => go(context, const MenuScreen()));
    } else {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) fxKey.currentState?.burst(centerOf(_scoreKey), n: 50);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = AppState.instance.journey;
    if (j == null) return const Scaffold(body: SizedBox());
    final st = j.stats;
    final f = sc(context);
    final h = MediaQuery.sizeOf(context).height;
    return _backToMenu(
      context,
      Scaffold(
        body: ScreenBg(
          image: Img.bgMenu,
          dim: true,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: 14 * f),
              _title(context, 'YOUR RESULTS', size: 38),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(children: [
                    SizedBox(height: 6 * f),
                    Stars(count: st.stars, size: 54 * f),
                    FriendAvatar(asset: Img.armaan, name: 'Armaan', size: math.min(130 * f, h * .16)),
                    SizedBox(height: 10 * f),
                    TweenAnimationBuilder<double>(
                      key: _scoreKey,
                      tween: Tween(begin: 0, end: st.score.toDouble()),
                      duration: const Duration(milliseconds: 900),
                      builder: (_, v, __) => OutlinedText('${v.round()}', size: 60 * f, fill: const Color(0xFFFFE45A), stroke: const Color(0xFF8A3A04)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 5, 16, 7),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE5352B), Color(0xFF8E1410)]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF5E0B08), width: 3),
                        boxShadow: const [BoxShadow(color: Color(0xFF4A0806), offset: Offset(0, 4))],
                      ),
                      child: Text(j.sample ? 'SAMPLE DATA' : st.achievement, style: game(19 * f)),
                    ),
                    SizedBox(height: 16 * f),
                    LayoutBuilder(builder: (ctx, box) {
                      final w = (box.maxWidth - 20) / 3;
                      final items = [
                        (glyph('check', color: C.green), '${st.solved}/11', 'Solved'),
                        (glyph('x', color: C.red), '${st.wrong}', 'Wrong Tries'),
                        (Image.asset(Img.wand), '${st.hints}', 'Hints Used'),
                        (glyph('flame', color: C.orange), '${st.bestStreak}', 'Best Streak'),
                        (glyph('clock', color: const Color(0xFF1E88C8)), fmtTime(st.timeSeconds), 'Time Taken'),
                        (Image.asset(Img.gem), '${st.best}', 'Best Score'),
                      ];
                      return Wrap(spacing: 10, runSpacing: 12, children: [
                        for (final it in items)
                          Container(
                            width: w,
                            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.cream, Color(0xFFF1D99B)]),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFA3410A), width: 3),
                              boxShadow: const [BoxShadow(color: C.brown, offset: Offset(0, 5))],
                            ),
                            child: Column(children: [
                              SizedBox(width: 26, height: 26, child: it.$1),
                              FittedBox(fit: BoxFit.scaleDown, child: Text(it.$2, style: game(25 * f, color: C.brown))),
                              FittedBox(fit: BoxFit.scaleDown, child: Text(it.$3.toUpperCase(), style: body(11, color: const Color(0xFF8A5A2A)))),
                            ]),
                          ),
                      ]);
                    }),
                    SizedBox(height: 16 * f),
                  ]),
                ),
              ),
              GameButton('NEXT', fontSize: 28 * f, onTap: () => go(context, const PuzzleJourneyScreen())),
              SizedBox(height: 12 * f),
              GameButton('DOWNLOAD RESULT', style: BtnStyle.green, fontSize: 18 * f, onTap: () => showPosterPreview(context, PosterKind.result)),
              SizedBox(height: 18 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

// ================================================================ PUZZLE JOURNEY
class PuzzleJourneyScreen extends StatelessWidget {
  const PuzzleJourneyScreen({super.key});

  void _review(BuildContext context) => showGamePopup(context, (ctx) => Panel(
        title: 'ALL QUESTIONS',
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .58),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: kQuestions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final q = kQuestions[i];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFFFFBEA), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE0B870), width: 2)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FriendAvatar(asset: q.pfpAsset, name: q.name, size: 54),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
                          Text('${two(q.id)} — ${q.name.toUpperCase()}', style: game(19, color: const Color(0xFF2E8A1E))),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1), decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(8)), child: Text('SOLVED', style: body(11, color: Colors.white))),
                        ]),
                        const SizedBox(height: 2),
                        Text(q.text, style: body(14, color: const Color(0xFF4A2A0A), weight: FontWeight.w700)),
                      ]),
                    ),
                  ]),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          GameButton('CLOSE', fontSize: 20, onTap: () => Navigator.pop(ctx)),
        ]),
      ));

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final j = AppState.instance.journey;
    return _backToMenu(
      context,
      Scaffold(
        body: ScreenBg(
          image: Img.bgGame,
          particles: false,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: 14 * f),
              _title(context, 'YOUR PUZZLE JOURNEY', size: 32),
              const Expanded(child: Padding(padding: EdgeInsets.all(10), child: SolvedBoard())),
              GameButton('REVIEW QUESTIONS', style: BtnStyle.green, fontSize: 18 * f, onTap: () => _review(context)),
              SizedBox(height: 14 * f),
              Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
                GameButton('DOWNLOAD PUZZLE', fontSize: 18 * f, onTap: () => showPosterPreview(context, PosterKind.puzzle)),
                GameButton('NEXT', fontSize: 26 * f, onTap: () => go(context, (j?.hints.isNotEmpty ?? false) ? const HintJourneyScreen() : const ExperienceScreen())),
              ]),
              SizedBox(height: 18 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

// ================================================================ HINT JOURNEY
class HintJourneyScreen extends StatefulWidget {
  const HintJourneyScreen({super.key});
  @override
  State<HintJourneyScreen> createState() => _HintJourneyScreenState();
}

class _HintJourneyScreenState extends State<HintJourneyScreen> {
  final _pc = PageController(viewportFraction: .9);
  int _i = 0;

  @override
  void initState() {
    super.initState();
    if (AppState.instance.journey?.hints.isEmpty ?? true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => go(context, const ExperienceScreen()));
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hints = AppState.instance.journey?.hints ?? const <HintRecord>[];
    final f = sc(context);
    return _backToMenu(
      context,
      Scaffold(
        body: ScreenBg(
          image: Img.bgMenu,
          dim: true,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: 14 * f),
              _title(context, 'YOUR HINT JOURNEY', size: 34),
              Text('Private — never included in shared posters', style: body(13, color: C.cream)),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: hints.length,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (_, i) => Padding(padding: const EdgeInsets.fromLTRB(6, 22, 6, 18), child: _HintCard(h: hints[i])),
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Opacity(opacity: _i > 0 ? 1 : 0, child: SquareButton(semantic: 'Previous hint', size: 54, icon: glyph('left'), onTap: () => _pc.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut))),
                SizedBox(width: 80, child: Center(child: OutlinedText('${hints.isEmpty ? 0 : _i + 1}/${hints.length}', size: 22))),
                Opacity(opacity: _i < hints.length - 1 ? 1 : 0, child: SquareButton(semantic: 'Next hint', size: 54, icon: glyph('right'), onTap: () => _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut))),
              ]),
              SizedBox(height: 14 * f),
              GameButton('CONTINUE', fontSize: 26 * f, onTap: () => go(context, const ExperienceScreen())),
              SizedBox(height: 18 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  final HintRecord h;
  const _HintCard({required this.h});
  @override
  Widget build(BuildContext context) {
    final q = questionById(h.questionId);
    return Panel(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            FriendAvatar(asset: q.pfpAsset, name: q.name, size: 70),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('QUESTION ${two(q.id)}', style: game(15, color: C.red)),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(q.name.toUpperCase(), style: game(26, color: const Color(0xFF2E8A1E)))),
              ]),
            ),
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE45A), Color(0xFFFF9F16)]), borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: C.btnShadow, offset: Offset(0, 4))]),
              child: OutlinedText(h.letter, size: 28, stroke: const Color(0xFF8A3A04)),
            ),
          ]),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFE9B5), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE0A84A), width: 2)),
            child: Text(h.question, style: body(15, color: const Color(0xFF5A2A06))),
          ),
          const SizedBox(height: 12),
          Row(children: [Image.asset(Img.wand, width: 30), const SizedBox(width: 6), Text('YOUR ANSWER', style: game(18, color: C.brown))]),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFFFFBEA), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFC9963A), width: 2)),
            child: Text(h.answer, style: body(16, weight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}

// ================================================================ EXPERIENCE
class ExperienceScreen extends StatefulWidget {
  const ExperienceScreen({super.key});
  @override
  State<ExperienceScreen> createState() => _ExperienceScreenState();
}

class _ExperienceScreenState extends State<ExperienceScreen> {
  final s = AppState.instance;
  late final TextEditingController _c = TextEditingController(text: s.journey?.experience ?? s.expDraft);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    s.saveDraft(_c.text);
    _c.dispose();
    super.dispose();
  }

  void _changed(String t) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => s.saveDraft(t));
  }

  void _submit() {
    final t = _c.text; // exact text, never trimmed or corrected
    if (t.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    s.saveDraft(t);
    s.submitExperience(t);
    AudioService.instance.sfx('submitted');
    go(context, const ExperienceDoneScreen());
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final kb = MediaQuery.viewInsetsOf(context).bottom > 0;
    return _backToMenu(
      context,
      Scaffold(
        resizeToAvoidBottomInset: true,
        body: ScreenBg(
          image: Img.bgMenu,
          dim: true,
          particles: !kb,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: 10 * f),
              _title(context, 'HOW WAS YOUR EXPERIENCE?', size: 30),
              if (!kb)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(children: [
                    FriendAvatar(asset: Img.armaan, name: 'Armaan', size: 84 * f),
                    const SizedBox(width: 14),
                    Expanded(child: Text('We made this little surprise just for you.\nTell us how you felt playing it! ❤️', style: body(15 * f, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 6)]))),
                  ]),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                  child: ParchmentField(controller: _c, hint: 'Write your experience here...', expands: true, onChanged: _changed),
                ),
              ),
              GameButton('SUBMIT', fontSize: 28 * f, onTap: _c.text.trim().isEmpty ? null : _submit),
              SizedBox(height: 8 * f),
              GameButton('Skip', style: BtnStyle.ghost, fontSize: 16, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6), onTap: () => go(context, const ShareHubScreen())),
              SizedBox(height: 12 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

// ================================================================ EXPERIENCE SUBMITTED
class ExperienceDoneScreen extends StatefulWidget {
  const ExperienceDoneScreen({super.key});
  @override
  State<ExperienceDoneScreen> createState() => _ExperienceDoneScreenState();
}

class _ExperienceDoneScreenState extends State<ExperienceDoneScreen> {
  late final Future<Poster> _poster = PosterRenderer.render(PosterKind.experience, AppState.instance.journey!);
  final _imgKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _poster.then((_) => Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) fxKey.currentState?.burst(centerOf(_imgKey), n: 50);
        }));
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return _backToMenu(
      context,
      Scaffold(
        body: ScreenBg(
          image: Img.bgMenu,
          dim: true,
          hearts: true,
          child: SafeArea(
            child: Column(children: [
              SizedBox(height: 14 * f),
              _title(context, 'THANK YOU, ARMAAN!', size: 34),
              Text('Your words made our day. ❤️', style: body(17 * f, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 6)])),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: FutureBuilder<Poster>(
                    future: _poster,
                    builder: (_, snap) {
                      if (snap.hasError) return Center(child: Text('Could not create the poster.', style: body(16, color: Colors.white)));
                      if (!snap.hasData) return const Center(child: LoaderDotsSmall());
                      return Center(
                        child: Container(
                          key: _imgKey,
                          decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 4), borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 10))]),
                          child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(snap.data!.png, fit: BoxFit.contain)),
                        ),
                      );
                    },
                  ),
                ),
              ),
              GameButton('DOWNLOAD IMAGE', fontSize: 26 * f, onTap: () => savePoster(context, PosterKind.experience)),
              SizedBox(height: 12 * f),
              Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 10, children: [
                GameButton('EDIT EXPERIENCE', style: BtnStyle.green, fontSize: 17 * f, onTap: () => go(context, const ExperienceScreen())),
                GameButton('CONTINUE', fontSize: 17 * f, onTap: () => go(context, const ShareHubScreen())),
              ]),
              SizedBox(height: 18 * f),
            ]),
          ),
        ),
      ),
    );
  }
}

// ================================================================ SHARE HUB
class ShareHubScreen extends StatefulWidget {
  const ShareHubScreen({super.key});
  @override
  State<ShareHubScreen> createState() => _ShareHubScreenState();
}

class _ShareHubScreenState extends State<ShareHubScreen> {
  final s = AppState.instance;
  late final TextEditingController _tweet = TextEditingController(text: s.tweet ?? s.tweetText());
  bool _busy = false;

  bool get _hasExp => s.journey?.experience?.trim().isNotEmpty ?? false;
  List<PosterKind> get _available => [PosterKind.result, PosterKind.puzzle, if (_hasExp) PosterKind.experience];

  @override
  void dispose() {
    _tweet.dispose();
    super.dispose();
  }

  Future<void> _downloadAll() async {
    if (_busy) return;
    setState(() => _busy = true);
    var ok = 0;
    for (final k in _available) {
      if (await savePoster(context, k, silent: true)) ok++;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok > 0) {
      AudioService.instance.sfx('saved');
      showSuccessToast(context, '$ok IMAGE${ok == 1 ? '' : 'S'} SAVED!', 'Saved to Pictures/Who Asked That', success: true);
    } else {
      showSuccessToast(context, 'SAVE FAILED', 'No images could be saved. Try sharing instead.', success: false);
    }
  }

  Future<void> _shareFiles() async {
    final j = s.journey;
    if (j == null) return;
    final files = <String, Uint8List>{};
    for (final k in _available) {
      files[k.fileName] = (await PosterRenderer.render(k, j)).png;
    }
    await NativeService.sharePngs(files, text: _tweet.text);
  }

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    final j = s.journey;
    if (j == null) return const Scaffold(body: SizedBox());
    final w = MediaQuery.sizeOf(context).width;
    return _backToMenu(
      context,
      Scaffold(
        body: ScreenBg(
          image: Img.bgGame,
          particles: false,
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(children: [
                SizedBox(height: 14 * f),
                _title(context, 'SHARE YOUR JOURNEY', size: 34),
                Text('Let your friends see how well you know them!', textAlign: TextAlign.center, style: body(14 * f, color: Colors.white)),
                SizedBox(
                  height: w * .58 * 1.25 + 100,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                    children: [
                      _Collectible(kind: PosterKind.result, label: 'MY RESULTS', width: w * .58),
                      _Collectible(kind: PosterKind.puzzle, label: 'MY COMPLETED PUZZLE', width: w * .58),
                      _hasExp
                          ? _Collectible(kind: PosterKind.experience, label: 'MY EXPERIENCE', width: w * .58)
                          : _WriteExperienceCard(width: w * .58),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: TextField(
                    controller: _tweet,
                    minLines: 4,
                    maxLines: 7,
                    onChanged: s.saveTweet,
                    style: body(14, weight: FontWeight.w700),
                    decoration: InputDecoration(
                      labelText: 'Your tweet (editable)',
                      labelStyle: body(13, color: C.brown),
                      filled: true,
                      fillColor: const Color(0xFFFFFBEA),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFA3410A), width: 3)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.orange, width: 3)),
                    ),
                  ),
                ),
                SizedBox(height: 16 * f),
                GameButton(_busy ? 'SAVING...' : 'DOWNLOAD ALL (${_available.length})', fontSize: 24 * f, onTap: _busy ? null : _downloadAll),
                SizedBox(height: 12 * f),
                Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
                  GameButton('COPY TWEET', style: BtnStyle.green, fontSize: 17 * f, onTap: () async {
                    await NativeService.copy(_tweet.text);
                    if (context.mounted) showSuccessToast(context, 'COPIED!', 'Tweet text is on your clipboard.');
                  }),
                  GameButton('SHARE ON X', style: BtnStyle.green, fontSize: 17 * f, onTap: () async {
                    await NativeService.copy(_tweet.text);
                    final ok = await NativeService.openXCompose(_tweet.text);
                    if (context.mounted) {
                      showSuccessToast(context, ok ? 'OPENING X' : 'COULD NOT OPEN X', ok ? 'Attach your saved images, then you post it.' : 'Tweet copied — open X and paste it.', success: ok);
                    }
                  }),
                  GameButton('SHARE IMAGES', style: BtnStyle.green, fontSize: 17 * f, onTap: _shareFiles),
                  if (AppConfig.hasValidPostUrl)
                    GameButton('OPEN BIRTHDAY POST', style: BtnStyle.green, fontSize: 17 * f, onTap: () => NativeService.openUrl(AppConfig.originalPostUrl)),
                ]),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text('X can’t auto-attach images: Download → Copy tweet → Open X → attach images.', textAlign: TextAlign.center, style: body(12, color: Colors.white70, weight: FontWeight.w700)),
                ),
                SizedBox(height: 16 * f),
                GameButton('BIRTHDAY SURPRISE', style: BtnStyle.red, fontSize: 22 * f, onTap: () => go(context, const CelebrationScreen())),
                SizedBox(height: 22 * f),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Collectible extends StatelessWidget {
  final PosterKind kind;
  final String label;
  final double width;
  const _Collectible({required this.kind, required this.label, required this.width});
  @override
  Widget build(BuildContext context) {
    final j = AppState.instance.journey!;
    return Container(
      width: width,
      margin: const EdgeInsets.only(right: 14),
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.cream, Color(0xFFF1D99B)]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFA3410A), width: 3),
            boxShadow: const [BoxShadow(color: C.brown, offset: Offset(0, 6))],
          ),
          child: Column(children: [
            GestureDetector(
              onTap: () => showPosterPreview(context, kind),
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: FutureBuilder<Poster>(
                    future: PosterRenderer.render(kind, j),
                    builder: (_, snap) => snap.hasData
                        ? Image.memory(snap.data!.png, fit: BoxFit.cover, alignment: Alignment.topCenter, cacheWidth: 600)
                        : const ColoredBox(color: Color(0xFF2C6B36), child: Center(child: LoaderDotsSmall())),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: game(17, color: C.brown))),
          ]),
        ),
        Positioned(right: -6, top: -8, child: SquareButton(semantic: 'Download $label', size: 46, icon: glyph('download'), onTap: () => savePoster(context, kind))),
      ]),
    );
  }
}

class _WriteExperienceCard extends StatelessWidget {
  final double width;
  const _WriteExperienceCard({required this.width});
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        margin: const EdgeInsets.only(right: 14),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.cream, Color(0xFFF1D99B)]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFA3410A), width: 3),
          boxShadow: const [BoxShadow(color: C.brown, offset: Offset(0, 6))],
        ),
        child: Column(children: [
          AspectRatio(
            aspectRatio: 4 / 5,
            child: Center(child: GameButton('WRITE EXPERIENCE', fontSize: 16, onTap: () => go(context, const ExperienceScreen()))),
          ),
          const SizedBox(height: 8),
          Text('MY EXPERIENCE', style: game(17, color: C.brown)),
        ]),
      );
}
