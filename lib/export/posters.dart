import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/game_data.dart';
import '../engine/crossword.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

enum PosterKind { result, puzzle, experience }

extension PosterKindX on PosterKind {
  String get fileName => const {
        PosterKind.result: 'who_asked_that_armaan_results.png',
        PosterKind.puzzle: 'who_asked_that_armaan_completed_puzzle.png',
        PosterKind.experience: 'who_asked_that_armaan_experience.png',
      }[this]!;
  String get title => const {PosterKind.result: 'RESULT POSTER', PosterKind.puzzle: 'COMPLETED PUZZLE', PosterKind.experience: 'MY EXPERIENCE'}[this]!;
}

class Poster {
  final Uint8List png;
  final int width, height;
  final int? splitAt; // puzzle poster: y where questions start (for 2-part export)
  Poster(this.png, this.width, this.height, {this.splitAt});
}

/// Renders posters with dart:ui Canvas — independent of screen size, no UI controls.
class PosterRenderer {
  static final Map<String, ui.Image> _img = {};
  static final Map<String, Poster> _cache = {};

  static Future<ui.Image> _load(String asset) async {
    final cached = _img[asset];
    if (cached != null) return cached;
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return _img[asset] = frame.image;
  }

  static Future<ui.Image?> _tryLoad(String asset) async {
    try {
      return await _load(asset);
    } catch (_) {
      return null;
    }
  }

  static String _key(PosterKind k, Journey j) =>
      '${k.name}|${j.completedAt}|${j.stats.toJson()}|${k == PosterKind.experience ? j.experience : ''}|${j.sample}';

  static Future<Poster> render(PosterKind k, Journey j) async {
    final key = _key(k, j);
    final hit = _cache[key];
    if (hit != null) return hit;
    final p = switch (k) {
      PosterKind.result => await _result(j),
      PosterKind.puzzle => await _puzzle(j),
      PosterKind.experience => await _experience(j),
    };
    _cache[key] = p;
    return p;
  }

  static Future<Poster> _finish(ui.PictureRecorder rec, int w, int h, {int? splitAt}) async {
    final pic = rec.endRecording();
    final img = await pic.toImage(w, h);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    return Poster(bd!.buffer.asUint8List(), w, h, splitAt: splitAt);
  }

  /// Crops a poster vertically (used for the optional 2-part puzzle export).
  static Future<Uint8List> crop(Poster p, int top, int bottom) async {
    final codec = await ui.instantiateImageCodec(p.png);
    final src = (await codec.getNextFrame()).image;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawImageRect(src, Rect.fromLTWH(0, top.toDouble(), p.width.toDouble(), (bottom - top).toDouble()), Rect.fromLTWH(0, 0, p.width.toDouble(), (bottom - top).toDouble()), Paint());
    final img = await rec.endRecording().toImage(p.width, bottom - top);
    return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }

  // ---------------------------------------------------------------- drawing helpers
  static void _cover(Canvas c, ui.Image img, Rect dst) {
    final s = math.max(dst.width / img.width, dst.height / img.height);
    final sw = dst.width / s, sh = dst.height / s;
    final src = Rect.fromLTWH((img.width - sw) / 2, (img.height - sh) / 2, sw, sh);
    c.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.high);
  }

  static void _draw(Canvas c, ui.Image img, Rect dst, {bool flipX = false}) {
    c.save();
    if (flipX) {
      c.translate(dst.center.dx, 0);
      c.scale(-1, 1);
      c.translate(-dst.center.dx, 0);
    }
    c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, Paint()..filterQuality = FilterQuality.high);
    c.restore();
  }

  static TextPainter _tp(String text, TextStyle style, {double? maxWidth, TextAlign align = TextAlign.center}) {
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, textAlign: align);
    tp.layout(maxWidth: maxWidth ?? double.infinity);
    return tp;
  }

  /// Centered outlined game text. Returns its height.
  static double _outlined(Canvas c, String t, double cx, double top, double size, {Color fill = Colors.white, Color stroke = C.darkGreen, double? maxWidth}) {
    final st = TextStyle(fontFamily: 'Lilita', fontSize: size, height: 1.1, foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = size * .18..strokeJoin = StrokeJoin.round..color = stroke);
    final a = _tp(t, st, maxWidth: maxWidth);
    final b = _tp(t, TextStyle(fontFamily: 'Lilita', fontSize: size, height: 1.1, color: fill), maxWidth: maxWidth);
    a.paint(c, Offset(cx - a.width / 2, top + size * .06));
    a.paint(c, Offset(cx - a.width / 2, top));
    b.paint(c, Offset(cx - b.width / 2, top));
    return b.height;
  }

  static void _goldText(Canvas c, String t, double cx, double top, double size) {
    final stroke = Paint()..style = PaintingStyle.stroke..strokeWidth = size * .16..strokeJoin = StrokeJoin.round..color = const Color(0xFF7A2A04);
    final base = _tp(t, TextStyle(fontFamily: 'Lilita', fontSize: size, height: 1.0, color: const Color(0xFF9C3B06)));
    final x = cx - base.width / 2;
    _tp(t, TextStyle(fontFamily: 'Lilita', fontSize: size, height: 1.0, foreground: stroke)).paint(c, Offset(x, top + size * .08));
    base.paint(c, Offset(x, top + size * .08));
    _tp(t, TextStyle(fontFamily: 'Lilita', fontSize: size, height: 1.0, foreground: stroke)).paint(c, Offset(x, top));
    final grad = Paint()
      ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, top + base.height), const [Color(0xFFFFF27A), Color(0xFFFFD12E), Color(0xFFFF9A16)], const [0, .5, 1]);
    _tp(t, TextStyle(fontFamily: 'Lilita', fontSize: size, height: 1.0, foreground: grad)).paint(c, Offset(x, top));
  }

  static void _avatar(Canvas c, ui.Image? img, Offset ctr, double r, String name) {
    c.drawCircle(ctr.translate(0, r * .06), r * 1.16, Paint()..color = const Color(0xFF8A3A04));
    c.drawCircle(ctr, r * 1.13, Paint()..shader = ui.Gradient.linear(ctr - Offset(r, r), ctr + Offset(r, r), const [Color(0xFFFFF27A), Color(0xFFFF9A16), Color(0xFFC25A06)], const [0, .5, 1]));
    c.drawCircle(ctr, r * 1.03, Paint()..color = C.cream);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: ctr, radius: r)));
    if (img != null) {
      _cover(c, img, Rect.fromCircle(center: ctr, radius: r));
    } else {
      c.drawCircle(ctr, r, Paint()..color = const Color(0xFF5E35B1));
      final tp = _tp(name.isEmpty ? '?' : name[0], TextStyle(fontFamily: 'Lilita', fontSize: r, color: Colors.white));
      tp.paint(c, ctr - Offset(tp.width / 2, tp.height / 2));
    }
    c.restore();
  }

  static void _panel(Canvas c, Rect r, {double radius = 34}) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
    c.drawRRect(rr.shift(const Offset(0, 10)), Paint()..color = C.brown);
    c.drawRRect(rr, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [C.cream, Color(0xFFF1D99B)]));
    c.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = const Color(0xFFA3410A));
  }

  static void _star(Canvas c, Offset ctr, double R, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isOdd ? R * .45 : R;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = ctr + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    c.drawPath(path, p);
  }

  static void _sparkle(Canvas c, double x, double y, double s) {
    final p = Path()
      ..moveTo(x, y - s)
      ..quadraticBezierTo(x + s * .15, y - s * .15, x + s, y)
      ..quadraticBezierTo(x + s * .15, y + s * .15, x, y + s)
      ..quadraticBezierTo(x - s * .15, y + s * .15, x - s, y)
      ..quadraticBezierTo(x - s * .15, y - s * .15, x, y - s);
    c.drawPath(p, Paint()..color = Colors.white.withOpacity(.9));
  }

  static void _tile(Canvas c, double x, double y, double s, String ch, int? num) {
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, s, s), Radius.circular(s * .16));
    c.drawRRect(rr.shift(Offset(0, s * .07)), Paint()..color = const Color(0xFF1B5E12));
    c.drawRRect(rr, Paint()..shader = ui.Gradient.linear(Offset(x, y), Offset(x, y + s), const [Color(0xFF8EE07A), Color(0xFF55BE4C), Color(0xFF3BA436)], const [0, .55, 1]));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + s * .12, y + s * .07, s * .76, s * .26), Radius.circular(s * .12)), Paint()..color = Colors.white.withOpacity(.28));
    final sh = _tp(ch, TextStyle(fontFamily: 'Lilita', fontSize: s * .62, color: const Color(0xFF1B5E12), height: 1));
    final tp = _tp(ch, TextStyle(fontFamily: 'Lilita', fontSize: s * .62, color: Colors.white, height: 1));
    sh.paint(c, Offset(x + (s - tp.width) / 2, y + (s - tp.height) / 2 + s * .08));
    tp.paint(c, Offset(x + (s - tp.width) / 2, y + (s - tp.height) / 2 + s * .04));
    if (num != null) _tp('$num', TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: s * .24, color: const Color(0xFFE8FFE0))).paint(c, Offset(x + s * .07, y + s * .02));
  }

  static void _sampleMark(Canvas c, double cx, double cy, double size) {
    c.save();
    c.translate(cx, cy);
    c.rotate(-.35);
    final tp = _tp('SAMPLE DATA', TextStyle(fontFamily: 'Lilita', fontSize: size, color: const Color(0x38FF0000)));
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }

  // ---------------------------------------------------------------- 01 RESULT (1080x1350)
  static Future<Poster> _result(Journey j) async {
    const W = 1080.0, H = 1350.0;
    final bg = await _load(Img.bgMenu), logo = await _load(Img.logo), gifts = await _load(Img.gifts), balloons = await _load(Img.balloons);
    final arm = await _tryLoad(Img.armaan);
    final s = j.stats;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    _cover(c, bg, const Rect.fromLTWH(0, 0, W, H));
    c.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, H), const [Color(0x00000000), Color(0x4008280E), Color(0xC008280E)], const [0, .45, 1]));
    _draw(c, logo, const Rect.fromLTWH(W / 2 - 330, 28, 660, 370));
    // subtitle ribbon
    final rib = RRect.fromRectAndRadius(const Rect.fromLTWH(W / 2 - 270, 372, 540, 62), const Radius.circular(16));
    c.drawRRect(rib.shift(const Offset(0, 8)), Paint()..color = const Color(0xFF4A0806));
    c.drawRRect(rib, Paint()..shader = ui.Gradient.linear(const Offset(0, 372), const Offset(0, 434), const [Color(0xFFE5352B), Color(0xFF8E1410)]));
    c.drawRRect(rib, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xFF5E0B08));
    final sub = _tp(AppConfig.subtitle, const TextStyle(fontFamily: 'Lilita', fontSize: 34, color: Colors.white, height: 1));
    sub.paint(c, Offset(W / 2 - sub.width / 2, 403 - sub.height / 2));
    // stars
    final stars = s.stars;
    final pos = [(-170.0, 560.0, 70.0), (0.0, 520.0, 92.0), (170.0, 560.0, 70.0)];
    for (var i = 0; i < 3; i++) {
      final (dx, y, R) = pos[i];
      final ctr = Offset(W / 2 + dx, y);
      _star(c, ctr.translate(0, 6), R, Paint()..color = const Color(0xFF8A3A04));
      _star(c, ctr, R * .9, Paint()..shader = ui.Gradient.linear(ctr.translate(0, -R), ctr.translate(0, R), i < stars ? const [Color(0xFFFFF27A), Color(0xFFFF9A16)] : const [Color(0xFF3E7A44), Color(0xFF1B4A22)]));
    }
    _avatar(c, arm, const Offset(W / 2, 700), 118, 'Armaan');
    // completion badge
    c.save();
    c.translate(W / 2 + 150, 615);
    c.rotate(.18);
    final b = RRect.fromRectAndRadius(const Rect.fromLTWH(-112, -32, 224, 64), const Radius.circular(32));
    c.drawRRect(b.shift(const Offset(0, 6)), Paint()..color = const Color(0xFF1B5E12));
    c.drawRRect(b, Paint()..color = C.green);
    final bt = _tp('${s.solved}/11 DONE', const TextStyle(fontFamily: 'Lilita', fontSize: 30, color: Colors.white, height: 1));
    bt.paint(c, Offset(-bt.width / 2, -bt.height / 2));
    c.restore();
    _goldText(c, '${s.score}', W / 2, 845, 120);
    _outlined(c, s.achievement, W / 2, 965, 40, stroke: const Color(0xFF8E1410));
    _panel(c, const Rect.fromLTWH(70, 1030, W - 140, 220));
    final items = [('SOLVED', '${s.solved}/11'), ('WRONG TRIES', '${s.wrong}'), ('HINTS USED', '${s.hints}'), ('BEST STREAK', '${s.bestStreak}'), ('TIME', _fmt(s.timeSeconds))];
    const cw = (W - 180) / 5;
    for (var i = 0; i < items.length; i++) {
      final x = 90 + cw * i + cw / 2;
      final v = _tp(items[i].$2, const TextStyle(fontFamily: 'Lilita', fontSize: 58, color: C.brown, height: 1), maxWidth: cw - 8);
      v.paint(c, Offset(x - v.width / 2, 1080));
      final l = _tp(items[i].$1, const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 21, color: Color(0xFF8A5A2A)), maxWidth: cw - 6);
      l.paint(c, Offset(x - l.width / 2, 1158));
      if (i > 0) c.drawRect(Rect.fromLTWH(90 + cw * i - 1, 1065, 3, 150), Paint()..color = const Color(0xFFE0B870));
    }
    _draw(c, gifts, const Rect.fromLTWH(-30, 1170, 300, 160));
    _draw(c, gifts, const Rect.fromLTWH(W - 270, 1170, 300, 160), flipX: true);
    _draw(c, balloons, const Rect.fromLTWH(W - 200, 420, 140, 210));
    _outlined(c, AppConfig.birthdayPage, W / 2, 1282, 40, fill: C.gold, stroke: C.darkBrown);
    for (final e in [(150.0, 480.0, 26.0), (930.0, 780.0, 22.0), (120.0, 860.0, 18.0)]) {
      _sparkle(c, e.$1, e.$2, e.$3);
    }
    if (j.sample) _sampleMark(c, W / 2, H / 2, 120);
    return _finish(rec, W.toInt(), H.toInt());
  }

  // ---------------------------------------------------------------- 02 PUZZLE (1440 x dynamic)
  static Future<Poster> _puzzle(Journey j) async {
    const W = 1440.0;
    final cw = Crossword.instance;
    final bg = await _load(Img.bgMenu), logo = await _load(Img.logo);
    final arm = await _tryLoad(Img.armaan);
    final pfps = <ui.Image?>[];
    for (final q in kQuestions) {
      pfps.add(await _tryLoad(q.pfpAsset));
    }
    const textW = W - 2 * 80 - 160 - 50;
    const qStyle = TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 34, color: C.darkBrown, height: 1.35);
    final blocks = kQuestions.map((q) => _tp(q.text, qStyle, maxWidth: textW, align: TextAlign.left)).toList();
    const gridTop = 640.0, cell = 96.0, gap = 10.0, step = cell + gap;
    const gridH = kRows * step;
    const listTop = gridTop + gridH + 150;
    final blockH = blocks.map((b) => math.max(150.0, 84 + b.height + 28)).toList();
    final H = (listTop + blockH.fold<double>(0, (a, b) => a + b + 22) + 180).ceilToDouble();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(W, H), const [Color(0xFF2C6B36), Color(0xFF3E8A45), Color(0xFF1E4D25)], const [0, .5, 1]));
    for (var i = 0; i < (H / 500).ceil(); i++) {
      final y = i * 500.0;
      c.drawPath(Path()..moveTo(-100, y + 300)..lineTo(W + 100, y - 200)..lineTo(W + 100, y - 80)..lineTo(-100, y + 420)..close(), Paint()..color = Colors.white.withOpacity(.04));
    }
    const stripH = W * 460 / 1080;
    c.drawImageRect(bg, const Rect.fromLTWH(0, 0, 1080, 460), const Rect.fromLTWH(0, 0, W, stripH), Paint()..filterQuality = FilterQuality.high);
    c.drawRect(const Rect.fromLTWH(0, 0, W, stripH), Paint()..color = const Color(0x5910391C));
    c.drawRect(const Rect.fromLTWH(0, stripH - 140, W, 140), Paint()..shader = ui.Gradient.linear(const Offset(0, stripH - 140), const Offset(0, stripH), const [Color(0x002C6B36), Color(0xFF2C6B36)]));
    _draw(c, logo, const Rect.fromLTWH(W / 2 - 360, 20, 720, 403));
    _outlined(c, "Armaan's Completed Crossword", W / 2, 432, 60);
    _avatar(c, arm, const Offset(W / 2 - 180, 560), 62, 'Armaan');
    final badge = RRect.fromRectAndRadius(const Rect.fromLTWH(W / 2 - 90, 512, 350, 84), const Radius.circular(42));
    c.drawRRect(badge.shift(const Offset(0, 8)), Paint()..color = const Color(0xFF1B5E12));
    c.drawRRect(badge, Paint()..color = C.green);
    final bt = _tp('11/11 COMPLETED', const TextStyle(fontFamily: 'Lilita', fontSize: 46, color: Colors.white, height: 1));
    bt.paint(c, Offset(W / 2 + 85 - bt.width / 2, 554 - bt.height / 2));
    // board
    const bw = kCols * step, bx = (W - bw) / 2;
    final panel = RRect.fromRectAndRadius(const Rect.fromLTWH(bx - 40, gridTop - 40, bw + 70, gridH + 70), const Radius.circular(40));
    c.drawRRect(panel, Paint()..color = const Color(0x730A2810));
    c.drawRRect(panel, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Colors.white.withOpacity(.18));
    for (final e in cw.cells.values) {
      _tile(c, bx + e.c * step, gridTop + e.r * step, cell, e.ch, cw.starts[e.key]);
    }
    _outlined(c, 'WHO ASKED WHAT?', W / 2, listTop - 92, 64, fill: C.gold, stroke: const Color(0xFF5A1E02));
    var y = listTop;
    for (var i = 0; i < kQuestions.length; i++) {
      final q = kQuestions[i];
      final h = blockH[i];
      _panel(c, Rect.fromLTWH(80, y, W - 160, h), radius: 30);
      _avatar(c, pfps[i], Offset(160, y + h / 2), 52, q.name);
      final num = _tp(two(q.id), const TextStyle(fontFamily: 'Lilita', fontSize: 42, color: C.red, height: 1));
      num.paint(c, Offset(240, y + 26));
      _tp('— ${q.name.toUpperCase()}', const TextStyle(fontFamily: 'Lilita', fontSize: 42, color: Color(0xFF2E8A1E), height: 1)).paint(c, Offset(240 + num.width + 14, y + 26));
      blocks[i].paint(c, Offset(240, y + 84));
      y += h + 22;
    }
    _outlined(c, 'A birthday surprise from your X friends  •  ${AppConfig.birthdayPage}', W / 2, H - 110, 44, fill: C.gold, stroke: C.deep, maxWidth: W - 120);
    if (j.sample) _sampleMark(c, W / 2, 900, 160);
    return _finish(rec, W.toInt(), H.toInt(), splitAt: (listTop - 130).toInt());
  }

  // ---------------------------------------------------------------- 03 EXPERIENCE (1080 x >=1350)
  static Future<Poster> _experience(Journey j) async {
    const W = 1080.0;
    final text = j.experience ?? '';
    final bg = await _load(Img.bgMenu), logo = await _load(Img.logo), gifts = await _load(Img.gifts);
    final arm = await _tryLoad(Img.armaan);
    final fs = text.length > 1100 ? 34.0 : text.length > 500 ? 36.0 : 40.0;
    // Exact text: no trimming, correction or summarising. Line breaks preserved by TextPainter.
    final tp = _tp(text, TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: fs, color: C.darkBrown, height: 1.42), maxWidth: W - 300, align: TextAlign.left);
    const parchTop = 660.0;
    final ph = tp.height + 150;
    final H = math.max(1350.0, parchTop + ph + 360).ceilToDouble();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final bgH = math.max(H, 1920.0 * W / 1080);
    _cover(c, bg, Rect.fromLTWH(0, 0, W, bgH));
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, H), const [Color(0x0D000000), Color(0xB308280E)]));
    c.drawCircle(const Offset(W / 2, 560), 700, Paint()..shader = ui.Gradient.radial(const Offset(W / 2, 560), 700, const [Color(0x59FFE27A), Color(0x00FFE27A)]));
    _draw(c, logo, const Rect.fromLTWH(W / 2 - 280, 20, 560, 314));
    _outlined(c, AppConfig.subtitle, W / 2, 342, 36, stroke: const Color(0xFF8E1410));
    _avatar(c, arm, const Offset(W / 2, 485), 82, 'Armaan');
    _goldText(c, 'MY EXPERIENCE', W / 2, 585, 64);
    final pr = RRect.fromRectAndRadius(Rect.fromLTWH(80, parchTop, W - 160, ph), const Radius.circular(40));
    c.drawRRect(pr.shift(const Offset(0, 12)), Paint()..color = const Color(0xFF8A5A2A));
    c.drawRRect(pr, Paint()..shader = ui.Gradient.linear(Offset(0, parchTop), Offset(0, parchTop + ph), const [Color(0xFFFFFBEA), Color(0xFFF4DFA8)]));
    c.drawRRect(pr, Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = const Color(0xFFC9963A));
    const qs = TextStyle(fontFamily: 'Lilita', fontSize: 170, color: Color(0x73C9963A), height: 1);
    _tp('“', qs).paint(c, const Offset(100, parchTop - 10));
    final close = _tp('”', qs);
    close.paint(c, Offset(W - 100 - close.width, parchTop + ph - 120));
    tp.paint(c, const Offset(150, parchTop + 75));
    final sy = parchTop + ph + 40;
    _outlined(c, '— Armaan', W / 2, sy, 54, fill: C.gold, stroke: const Color(0xFF5A1E02));
    final ft = _tp('A birthday surprise from your X friends.', const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 34, color: C.cream));
    ft.paint(c, Offset(W / 2 - ft.width / 2, sy + 82));
    _outlined(c, AppConfig.birthdayPage, W / 2, sy + 138, 42, fill: C.gold, stroke: C.deep);
    _draw(c, gifts, Rect.fromLTWH(-40, H - 175, 280, 150));
    _draw(c, gifts, Rect.fromLTWH(W - 240, H - 175, 280, 150), flipX: true);
    _sparkle(c, 120, 460, 24);
    _sparkle(c, 960, 420, 20);
    if (j.sample) _sampleMark(c, W / 2, H / 2, 120);
    return _finish(rec, W.toInt(), H.toInt());
  }

  static String _fmt(int s) => '${s ~/ 60}:${two(s % 60)}';
  static String two(int n) => n.toString().padLeft(2, '0');
}
