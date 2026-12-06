import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../engine/crossword.dart';
import '../state/app_state.dart';
import 'theme.dart';

enum TileState { empty, selected, active, correct, wrong }

class TileView extends StatelessWidget {
  final double size;
  final String letter;
  final int? number;
  final TileState state;
  final bool hint;
  final double pulse; // 0..1
  final double sparkle; // 0..1 brightness boost
  const TileView({super.key, required this.size, required this.letter, this.number, required this.state, this.hint = false, this.pulse = 0, this.sparkle = 0});

  @override
  Widget build(BuildContext context) {
    late List<Color> g;
    late Color edge, drop, textC;
    switch (state) {
      case TileState.empty:
        g = const [Color(0xFFFFD3C2), Color(0xFFFFBFA8), Color(0xFFFFAE92)];
        edge = const Color(0xFFF08F6E); drop = const Color(0xFFC9704F); textC = C.brown;
      case TileState.selected:
        g = const [Color(0xFFFFE45A), Color(0xFFFFC12E), Color(0xFFFF9F16)];
        edge = const Color(0xFFE07B0C); drop = C.btnShadow; textC = C.brown;
      case TileState.active:
        g = [Color.lerp(const Color(0xFFFF7A6A), const Color(0xFFFF9A8A), pulse)!, const Color(0xFFEE4A44), const Color(0xFFD0322E)];
        edge = const Color(0xFFA81E1A); drop = const Color(0xFF7A120C); textC = Colors.white;
      case TileState.correct:
        g = const [Color(0xFF8EE07A), Color(0xFF55BE4C), Color(0xFF3BA436)];
        edge = const Color(0xFF2E8A2A); drop = const Color(0xFF1B5E12); textC = Colors.white;
      case TileState.wrong:
        g = const [Color(0xFFFF6B6B), Color(0xFFE03A3A), Color(0xFFC02020)];
        edge = const Color(0xFF8E1410); drop = const Color(0xFF6A0E08); textC = Colors.white;
    }
    final r = size * .17;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: g),
              boxShadow: [
                BoxShadow(color: edge, offset: Offset(0, size * .04)),
                BoxShadow(color: drop, offset: Offset(0, size * .09)),
                BoxShadow(color: Colors.black.withOpacity(.25), blurRadius: size * .15, offset: Offset(0, size * .14)),
                if (state == TileState.selected || state == TileState.active)
                  BoxShadow(color: (state == TileState.active ? const Color(0xFFFF4D4D) : C.gold).withOpacity(.45 + .25 * pulse), blurRadius: size * .4),
                if (sparkle > 0) BoxShadow(color: const Color(0xFFFFE27A).withOpacity(sparkle), blurRadius: size * .6, spreadRadius: size * .05),
              ],
            ),
          ),
        ),
        // glossy highlight
        Positioned(left: size * .13, right: size * .13, top: size * .07, height: size * .26, child: DecoratedBox(decoration: BoxDecoration(color: Colors.white.withOpacity(.28 + sparkle * .4), borderRadius: BorderRadius.circular(size)))),
        if (number != null)
          Positioned(left: size * .07, top: size * .02, child: Text('$number', style: body(math.max(8.0, size * .25), color: state == TileState.correct ? const Color(0xFFE8FFE0) : const Color(0xFF9A4A2A), weight: FontWeight.w800, height: 1.1))),
        if (letter.isNotEmpty)
          Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(letter),
              tween: Tween(begin: .3, end: 1),
              duration: const Duration(milliseconds: 280),
              curve: Curves.elasticOut,
              builder: (_, v, c) => Transform.scale(scale: v, child: c),
              child: Padding(
                padding: EdgeInsets.only(top: size * .06),
                child: Text(letter, style: game(size * .62, color: textC).copyWith(shadows: textC == Colors.white ? [Shadow(color: drop, offset: const Offset(0, 2))] : null)),
              ),
            ),
          ),
        if (hint) Positioned(right: -size * .1, top: -size * .14, child: Image.asset(Img.star, width: size * .42)),
      ]),
    );
  }
}

/// Interactive crossword board with pinch-zoom/pan and selected-word centering.
class CrosswordBoard extends StatefulWidget {
  final AppState state;
  final bool review; // read-only solved view
  final Set<String> wrongCells;
  final Map<String, double> sparkle;
  final void Function(String key)? onTap;
  final double pulse;
  final Map<String, GlobalKey>? tileKeys;
  const CrosswordBoard({super.key, required this.state, this.review = false, this.wrongCells = const {}, this.sparkle = const {}, this.onTap, this.pulse = 0, this.tileKeys});

  @override
  State<CrosswordBoard> createState() => _CrosswordBoardState();
}

class _CrosswordBoardState extends State<CrosswordBoard> with SingleTickerProviderStateMixin {
  final _tc = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  Animation<Matrix4>? _matAnim;
  int? _lastSel;
  double _step = 30;
  Size _viewport = Size.zero;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      if (_matAnim != null) _tc.value = _matAnim!.value;
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _tc.dispose();
    super.dispose();
  }

  void _centerOnSelected() {
    final scale = _tc.value.getMaxScaleOnAxis();
    if (scale <= 1.01 || widget.review) return;
    final w = widget.state.selWord;
    double cx = 0, cy = 0;
    for (final k in w.cells) {
      final c = widget.state.cw.cells[k]!;
      cx += c.c;
      cy += c.r;
    }
    cx = (cx / w.cells.length + .5) * _step;
    cy = (cy / w.cells.length + .5) * _step;
    final boardW = kCols * _step, boardH = kRows * _step;
    final offX = (_viewport.width - boardW) / 2, offY = (_viewport.height - boardH) / 2;
    var tx = _viewport.width / 2 - (offX + cx) * scale;
    var ty = _viewport.height / 2 - (offY + cy) * scale;
    tx = tx.clamp(_viewport.width - _viewport.width * scale, 0.0);
    ty = ty.clamp(_viewport.height - _viewport.height * scale, 0.0);
    final target = Matrix4.identity()
      ..translate(tx, ty)
      ..scale(scale);
    _matAnim = Matrix4Tween(begin: _tc.value, end: target).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    if (!widget.review && _lastSel != st.session.sel) {
      _lastSel = st.session.sel;
      WidgetsBinding.instance.addPostFrameCallback((_) => _centerOnSelected());
    }
    return LayoutBuilder(builder: (context, box) {
      _viewport = Size(box.maxWidth, box.maxHeight);
      final gap = math.max(3.0, box.maxWidth * .01);
      final cell = math.min((box.maxWidth - 16) / kCols, (box.maxHeight - 14) / kRows) - gap;
      final size = cell.clamp(16.0, 72.0);
      _step = size + gap;
      final sel = st.selWord;
      final active = st.activeCell;
      final tiles = <Widget>[];
      for (final e in st.cw.cells.entries) {
        final k = e.key;
        final c = e.value;
        TileState ts;
        if (widget.review || st.cellSolved(k)) {
          ts = TileState.correct;
        } else if (widget.wrongCells.contains(k)) {
          ts = TileState.wrong;
        } else if (k == active) {
          ts = TileState.active;
        } else if (sel.cells.contains(k)) {
          ts = TileState.selected;
        } else {
          ts = TileState.empty;
        }
        final letter = widget.review ? c.ch : (st.session.entries[k] ?? '');
        Widget t = TileView(
          key: widget.tileKeys?[k],
          size: size,
          letter: letter,
          number: st.cw.starts[k],
          state: ts,
          hint: !widget.review && st.session.hinted.contains(k),
          pulse: ts == TileState.active ? widget.pulse : 0,
          sparkle: widget.sparkle[k] ?? 0,
        );
        if (ts == TileState.wrong) t = _Shake(child: t);
        tiles.add(Positioned(
          left: c.c * _step,
          top: c.r * _step,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap == null ? null : () => widget.onTap!(k),
            child: Semantics(label: 'Tile ${c.r + 1}-${c.c + 1}', child: t),
          ),
        ));
      }
      final board = SizedBox(
        width: kCols * _step,
        height: kRows * _step,
        child: Stack(clipBehavior: Clip.none, children: tiles),
      );
      if (widget.review) return Center(child: board);
      return InteractiveViewer(
        transformationController: _tc,
        minScale: 1,
        maxScale: 2.6,
        boundaryMargin: const EdgeInsets.all(24),
        child: SizedBox(width: box.maxWidth, height: box.maxHeight, child: Center(child: board)),
      );
    });
  }
}

class _Shake extends StatelessWidget {
  final Widget child;
  const _Shake({required this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        builder: (_, v, c) => Transform.translate(offset: Offset(math.sin(v * math.pi * 6) * 6 * (1 - v), 0), child: c),
        child: child,
      );
}

/// Static solved board used for review and tutorial-free contexts.
class SolvedBoard extends StatelessWidget {
  const SolvedBoard({super.key});
  @override
  Widget build(BuildContext context) => CrosswordBoard(state: AppState.instance, review: true);
}

extension CrosswordX on Crossword {
  List<String> sortedByDiagonal() => (cells.keys.toList()..sort((a, b) => (cells[a]!.r + cells[a]!.c).compareTo(cells[b]!.r + cells[b]!.c)));
}
