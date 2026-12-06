import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/game_data.dart';
import '../services/audio_service.dart';
import 'theme.dart';

// ---------------------------------------------------------------- text
class OutlinedText extends StatelessWidget {
  final String text;
  final double size;
  final Color fill;
  final Color stroke;
  final TextAlign align;
  final int? maxLines;
  const OutlinedText(this.text, {super.key, this.size = 32, this.fill = Colors.white, this.stroke = C.darkGreen, this.align = TextAlign.center, this.maxLines});

  @override
  Widget build(BuildContext context) {
    final base = game(size, height: 1.05);
    return Stack(children: [
      Transform.translate(
        offset: Offset(0, size * 0.09),
        child: Text(text, textAlign: align, maxLines: maxLines, style: base.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = size * 0.2..strokeJoin = StrokeJoin.round..color = stroke)),
      ),
      Text(text, textAlign: align, maxLines: maxLines, style: base.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = size * 0.18..strokeJoin = StrokeJoin.round..color = stroke)),
      Text(text, textAlign: align, maxLines: maxLines, style: base.copyWith(color: fill)),
    ]);
  }
}

// ---------------------------------------------------------------- leaf decoration
class LeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p1 = Path()
      ..moveTo(0, s.height / 2)
      ..cubicTo(s.width * .27, -s.height * .45, s.width * .73, -s.height * .5, s.width, s.height / 2)
      ..cubicTo(s.width * .73, s.height * 1.5, s.width * .27, s.height * 1.45, 0, s.height / 2);
    canvas.drawPath(p1, Paint()..color = const Color(0xFF2E8B22));
    final p2 = Path()
      ..moveTo(0, s.height / 2)
      ..cubicTo(s.width * .27, -s.height * .35, s.width * .71, -s.height * .4, s.width * .95, s.height * .45)
      ..cubicTo(s.width * .69, s.height * .7, s.width * .27, s.height * .65, 0, s.height / 2);
    canvas.drawPath(p2, Paint()..color = const Color(0xFF7ED957));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Leaf extends StatelessWidget {
  final double width;
  final double angle;
  const Leaf({super.key, this.width = 44, this.angle = 0});
  @override
  Widget build(BuildContext context) => Transform.rotate(angle: angle, child: CustomPaint(size: Size(width, width * .5), painter: LeafPainter()));
}

// ---------------------------------------------------------------- buttons
enum BtnStyle { gold, green, red, ghost }

class GameButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final BtnStyle style;
  final double fontSize;
  final EdgeInsets padding;
  final bool leaves;
  final double? width;
  const GameButton(this.label, {super.key, this.onTap, this.style = BtnStyle.gold, this.fontSize = 24, this.padding = const EdgeInsets.fromLTRB(28, 12, 28, 14), this.leaves = false, this.width});

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    late List<Color> grad;
    late Color border, shadow, text, textShadow;
    switch (widget.style) {
      case BtnStyle.gold:
        grad = const [Color(0xFFFFF27A), Color(0xFFFFD12E), Color(0xFFFFA41C)];
        border = const Color(0xFFA3410A); shadow = C.btnShadow; text = C.brown; textShadow = const Color(0xFFFFF4B0);
      case BtnStyle.green:
        grad = const [Color(0xFF9BEA55), Color(0xFF4FB52B), Color(0xFF2E8A1E)];
        border = const Color(0xFF1B5E12); shadow = const Color(0xFF154A10); text = Colors.white; textShadow = const Color(0xFF1B5E12);
      case BtnStyle.red:
        grad = const [Color(0xFFFF8A7A), Color(0xFFE8433A), Color(0xFFB5231B)];
        border = const Color(0xFF7A120C); shadow = const Color(0xFF6A0E08); text = Colors.white; textShadow = const Color(0xFF7A120C);
      case BtnStyle.ghost:
        grad = const [Color(0x33000000), Color(0x33000000)];
        border = const Color(0x99FFFFFF); shadow = Colors.transparent; text = Colors.white; textShadow = Colors.black26;
    }
    final depth = widget.style == BtnStyle.ghost ? 0.0 : 6.0;
    final btn = AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      width: widget.width,
      transform: Matrix4.translationValues(0, _down ? depth - 1 : 0, 0),
      padding: widget.padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: grad),
        borderRadius: BorderRadius.circular(widget.fontSize * 0.7),
        border: Border.all(color: border, width: widget.style == BtnStyle.ghost ? 2 : 3),
        boxShadow: depth == 0
            ? null
            : [
                BoxShadow(color: shadow, offset: Offset(0, _down ? 1 : depth)),
                BoxShadow(color: Colors.black.withOpacity(.3), blurRadius: 14, offset: Offset(0, _down ? 3 : 11)),
              ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.fontSize * 0.7),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [Colors.white.withOpacity(widget.style == BtnStyle.ghost ? 0 : .28), Colors.white.withOpacity(0)]),
      ),
      child: Text(widget.label,
          textAlign: TextAlign.center,
          style: game(widget.fontSize, color: text).copyWith(shadows: [Shadow(color: textShadow, offset: const Offset(0, 2))])),
    );
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                AudioService.instance.sfx('click');
                widget.onTap!();
              }
            : null,
        child: widget.leaves
            ? Stack(clipBehavior: Clip.none, children: [
                btn,
                const Positioned(left: -14, top: -12, child: Leaf(width: 46, angle: -0.35)),
                const Positioned(right: -14, bottom: -8, child: Leaf(width: 46, angle: 2.8)),
              ])
            : btn,
      ),
    );
  }
}

class SquareButton extends StatefulWidget {
  final Widget icon;
  final VoidCallback onTap;
  final double size;
  final bool off;
  final String semantic;
  const SquareButton({super.key, required this.icon, required this.onTap, this.size = 60, this.off = false, required this.semantic});
  @override
  State<SquareButton> createState() => _SquareButtonState();
}

class _SquareButtonState extends State<SquareButton> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      label: widget.semantic,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) {
          setState(() => _down = false);
          AudioService.instance.sfx('click');
          widget.onTap();
        },
        child: ColorFiltered(
          colorFilter: widget.off
              ? const ColorFilter.matrix([0.33, 0.33, 0.33, 0, 0, 0.33, 0.33, 0.33, 0, 0, 0.33, 0.33, 0.33, 0, 0, 0, 0, 0, 1, 0])
              : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            width: s,
            height: s,
            transform: Matrix4.translationValues(0, _down ? 4 : 0, 0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE15A), Color(0xFFFFB21F), Color(0xFFF08A0E)]),
              borderRadius: BorderRadius.circular(s * .26),
              border: Border.all(color: const Color(0xFFA3410A), width: 3),
              boxShadow: [
                BoxShadow(color: C.btnShadow, offset: Offset(0, _down ? 1 : 5)),
                BoxShadow(color: Colors.black.withOpacity(.3), blurRadius: 10, offset: const Offset(0, 8)),
              ],
            ),
            child: Center(child: SizedBox(width: s * .56, height: s * .56, child: widget.icon)),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- icons (vector, no emoji)
class GlyphPainter extends CustomPainter {
  final String kind;
  final Color color;
  GlyphPainter(this.kind, {this.color = C.brown});
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final f = Paint()..color = color;
    final st = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (kind) {
      case 'sound':
        c.drawPath(Path()..moveTo(w * .12, w * .36)..lineTo(w * .32, w * .36)..lineTo(w * .55, w * .15)..lineTo(w * .55, w * .85)..lineTo(w * .32, w * .64)..lineTo(w * .12, w * .64)..close(), f);
        c.drawArc(Rect.fromCircle(center: Offset(w * .55, w * .5), radius: w * .17), -.9, 1.8, false, st);
        c.drawArc(Rect.fromCircle(center: Offset(w * .55, w * .5), radius: w * .32), -.9, 1.8, false, st);
      case 'music':
        c.drawLine(Offset(w * .38, w * .78), Offset(w * .38, w * .18), st);
        c.drawLine(Offset(w * .84, w * .68), Offset(w * .84, w * .1), st);
        c.drawLine(Offset(w * .38, w * .2), Offset(w * .84, w * .1), st);
        c.drawOval(Rect.fromCenter(center: Offset(w * .26, w * .78), width: w * .32, height: w * .25), f);
        c.drawOval(Rect.fromCenter(center: Offset(w * .72, w * .68), width: w * .32, height: w * .25), f);
      case 'menu':
        for (var i = 0; i < 3; i++) {
          final y = w * (.15 + i * .27);
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .05, y, w * .18, w * .17), Radius.circular(w * .04)), f);
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .3, y, w * .65, w * .17), Radius.circular(w * .04)), f);
        }
      case 'help':
        final tp = TextPainter(text: TextSpan(text: '?', style: game(w * 1.0, color: color)), textDirection: TextDirection.ltr)..layout();
        tp.paint(c, Offset((w - tp.width) / 2, (w - tp.height) / 2));
      case 'left':
        c.drawPath(Path()..moveTo(w * .66, w * .18)..lineTo(w * .3, w * .5)..lineTo(w * .66, w * .82), st..strokeWidth = w * .14);
      case 'right':
        c.drawPath(Path()..moveTo(w * .34, w * .18)..lineTo(w * .7, w * .5)..lineTo(w * .34, w * .82), st..strokeWidth = w * .14);
      case 'download':
        c.drawLine(Offset(w * .5, w * .12), Offset(w * .5, w * .62), st..strokeWidth = w * .13);
        c.drawPath(Path()..moveTo(w * .26, w * .42)..lineTo(w * .5, w * .66)..lineTo(w * .74, w * .42), st);
        c.drawLine(Offset(w * .18, w * .86), Offset(w * .82, w * .86), st);
      case 'check':
        c.drawPath(Path()..moveTo(w * .2, w * .52)..lineTo(w * .42, w * .74)..lineTo(w * .82, w * .28), st..strokeWidth = w * .14);
      case 'x':
        c.drawLine(Offset(w * .25, w * .25), Offset(w * .75, w * .75), st..strokeWidth = w * .14);
        c.drawLine(Offset(w * .75, w * .25), Offset(w * .25, w * .75), st);
      case 'clock':
        c.drawCircle(Offset(w * .5, w * .5), w * .42, st..strokeWidth = w * .1);
        c.drawLine(Offset(w * .5, w * .5), Offset(w * .5, w * .25), st);
        c.drawLine(Offset(w * .5, w * .5), Offset(w * .7, w * .62), st);
      case 'flame':
        c.drawPath(Path()..moveTo(w * .5, w * .05)..cubicTo(w * .85, w * .35, w * .9, w * .65, w * .5, w * .95)..cubicTo(w * .1, w * .65, w * .2, w * .4, w * .38, w * .3)..cubicTo(w * .38, w * .45, w * .45, w * .5, w * .5, w * .52)..cubicTo(w * .45, w * .35, w * .45, w * .2, w * .5, w * .05), f);
    }
  }

  @override
  bool shouldRepaint(covariant GlyphPainter old) => old.kind != kind || old.color != color;
}

Widget glyph(String kind, {Color color = C.brown}) => CustomPaint(painter: GlyphPainter(kind, color: color));

// ---------------------------------------------------------------- avatars & frames
class GoldFrame extends StatelessWidget {
  final Widget child;
  final double size;
  const GoldFrame({super.key, required this.child, required this.size});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .045),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(colors: [Color(0xFFFFF27A), Color(0xFFFF9A16), Color(0xFFFFE15A), Color(0xFFC25A06), Color(0xFFFFF27A)]),
          boxShadow: [
            const BoxShadow(color: Color(0xFF8A3A04), spreadRadius: 4),
            BoxShadow(color: Colors.black.withOpacity(.4), blurRadius: 24, offset: const Offset(0, 10)),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.cream, width: size * .025)),
          child: ClipOval(child: child),
        ),
      );
}

/// Friend avatar: supplied PFP, or an initials badge if the image is missing.
class FriendAvatar extends StatelessWidget {
  final String asset;
  final String name;
  final double size;
  const FriendAvatar({super.key, required this.asset, required this.name, required this.size});
  @override
  Widget build(BuildContext context) => GoldFrame(
        size: size,
        child: Image.asset(asset,
            fit: BoxFit.cover,
            cacheWidth: (size * 3).round(),
            errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF4527A0)])),
                  alignment: Alignment.center,
                  child: Text(name.isEmpty ? '?' : name[0], style: game(size * .4)),
                )),
      );
}

class Stars extends StatelessWidget {
  final int count;
  final double size;
  final bool animate;
  const Stars({super.key, required this.count, this.size = 60, this.animate = true});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          final big = i == 1;
          final img = Image.asset(i < count ? Img.star : Img.starEmpty, width: big ? size * 1.3 : size);
          final child = Padding(padding: EdgeInsets.only(bottom: big ? size * .2 : 0), child: img);
          if (!animate) return child;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 500 + i * 250),
            curve: Interval(i * .3, 1, curve: Curves.elasticOut),
            builder: (_, v, c) => Transform.scale(scale: v, child: c),
            child: child,
          );
        }),
      );
}

// ---------------------------------------------------------------- panels & popups
class Panel extends StatelessWidget {
  final String? title;
  final bool goldTitle;
  final Widget child;
  final EdgeInsets padding;
  const Panel({super.key, this.title, this.goldTitle = false, required this.child, this.padding = const EdgeInsets.fromLTRB(18, 34, 18, 20)});

  @override
  Widget build(BuildContext context) {
    final f = sc(context);
    return Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Container(
        margin: EdgeInsets.only(top: title == null ? 0 : 22 * f),
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.cream, C.parchment]),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFA3410A), width: 4),
          boxShadow: [const BoxShadow(color: C.brown, offset: Offset(0, 8)), BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 34, offset: const Offset(0, 18))],
        ),
        child: child,
      ),
      if (title != null)
        Positioned(
          top: 0,
          left: 12,
          right: 12,
          child: Center(
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: goldTitle ? const [Color(0xFFFFE45A), Color(0xFFFF9F16)] : const [Color(0xFF5DBB55), Color(0xFF2F7F31)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: goldTitle ? const Color(0xFFA3410A) : C.darkGreen, width: 3),
                boxShadow: [BoxShadow(color: goldTitle ? const Color(0xFFA3410A) : C.darkGreen, offset: const Offset(0, 5))],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title!, maxLines: 1, style: game(24 * f, color: goldTitle ? C.brown : Colors.white).copyWith(shadows: [Shadow(color: goldTitle ? const Color(0xFFFFF4B0) : C.darkGreen, offset: const Offset(0, 2))])),
              ),
            ),
          ),
        ),
    ]);
  }
}

Future<T?> showGamePopup<T>(BuildContext context, Widget Function(BuildContext) builder, {bool dismissible = false}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'popup',
    barrierColor: Colors.black.withOpacity(.6),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (ctx, a1, a2) => SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Material(type: MaterialType.transparency, child: builder(ctx))),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut, reverseCurve: Curves.easeIn).drive(Tween(begin: .6, end: 1)), child: child),
    ),
  );
}

Future<bool> confirmPopup(BuildContext context, String title, String text) async {
  final r = await showGamePopup<bool>(context, (ctx) => Panel(
        title: title,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text, textAlign: TextAlign.center, style: body(17, color: const Color(0xFF5A2A06))),
          const SizedBox(height: 18),
          Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
            GameButton('CANCEL', style: BtnStyle.green, fontSize: 19, onTap: () => Navigator.pop(ctx, false)),
            GameButton('YES', style: BtnStyle.red, fontSize: 19, onTap: () => Navigator.pop(ctx, true)),
          ]),
        ]),
      ));
  return r ?? false;
}

/// "IMAGE SAVED!" style toast with animated checkmark.
void showSuccessToast(BuildContext context, String title, String sub, {bool success = true}) {
  final overlay = Overlay.of(context);
  late OverlayEntry e;
  e = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.elasticOut,
          builder: (_, v, c) => Transform.scale(scale: .5 + .5 * v, child: Opacity(opacity: v.clamp(0, 1), child: c)),
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              width: 260,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.cream, C.parchment]),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFA3410A), width: 4),
                boxShadow: [const BoxShadow(color: C.brown, offset: Offset(0, 8)), BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 30)],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: success ? C.green : C.red),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    builder: (_, v, __) => Opacity(opacity: v, child: Padding(padding: const EdgeInsets.all(12), child: glyph(success ? 'check' : 'x', color: Colors.white))),
                  ),
                ),
                const SizedBox(height: 8),
                Text(title, textAlign: TextAlign.center, style: game(26, color: success ? const Color(0xFF2E8A1E) : C.red)),
                const SizedBox(height: 4),
                Text(sub, textAlign: TextAlign.center, style: body(15, color: const Color(0xFF6A3A10))),
              ]),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(e);
  Future.delayed(const Duration(milliseconds: 2100), () {
    if (e.mounted) e.remove();
  });
}

// ---------------------------------------------------------------- background + ambient particles
class AmbientParticles extends StatefulWidget {
  final int sparkles;
  final int leaves;
  final Color sparkleColor;
  final bool hearts;
  const AmbientParticles({super.key, this.sparkles = 18, this.leaves = 6, this.sparkleColor = Colors.white, this.hearts = false});
  @override
  State<AmbientParticles> createState() => _AmbientParticlesState();
}

class _AmbientParticlesState extends State<AmbientParticles> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
  late final List<List<double>> _p;
  @override
  void initState() {
    super.initState();
    final r = math.Random(7);
    _p = List.generate(widget.sparkles + widget.leaves, (_) => [r.nextDouble(), r.nextDouble(), .5 + r.nextDouble(), r.nextDouble()]);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(size: Size.infinite, painter: _AmbientPainter(_p, _c.value, widget.sparkles, widget.sparkleColor, widget.hearts)),
          ),
        ),
      );
}

class _AmbientPainter extends CustomPainter {
  final List<List<double>> p;
  final double t;
  final int sparkles;
  final Color col;
  final bool hearts;
  _AmbientPainter(this.p, this.t, this.sparkles, this.col, this.hearts);
  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < p.length; i++) {
      final e = p[i];
      if (i < sparkles) {
        final prog = (t * e[2] * 2 + e[3]) % 1;
        final y = s.height * (1.05 - prog * 1.15);
        final x = s.width * e[0] + math.sin(prog * 6 + i) * 14;
        final a = math.sin(prog * math.pi);
        if (hearts) {
          final tp = TextPainter(text: TextSpan(text: '❤', style: TextStyle(fontSize: 14 + e[1] * 14, color: const Color(0xFFFF5A6E).withOpacity(a * .85))), textDirection: TextDirection.ltr)..layout();
          tp.paint(c, Offset(x, y));
        } else {
          final r = 2 + e[1] * 3.5;
          c.drawCircle(Offset(x, y), r * 2.6, Paint()..color = col.withOpacity(.12 * a));
          c.drawCircle(Offset(x, y), r, Paint()..color = col.withOpacity(.6 * a));
        }
      } else {
        final prog = (t * e[2] * 1.6 + e[3]) % 1;
        final y = -30 + (s.height + 60) * prog;
        final x = s.width * e[0] + math.sin(prog * 8 + i) * 40;
        c.save();
        c.translate(x, y);
        c.rotate(prog * 9 + i);
        LeafPainter().paint(c, const Size(26, 13));
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientPainter old) => old.t != t;
}

class ScreenBg extends StatelessWidget {
  final String image;
  final Widget child;
  final bool dim;
  final bool particles;
  final bool hearts;
  const ScreenBg({super.key, required this.image, required this.child, this.dim = false, this.particles = true, this.hearts = false});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        Image.asset(image, fit: BoxFit.cover),
        if (dim)
          const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.2), radius: 1.1, colors: [Color(0x00000000), Color(0x99000000)]))),
        if (particles) AmbientParticles(hearts: hearts, leaves: hearts ? 0 : 6, sparkles: hearts ? 14 : 18),
        child,
      ]);
}

class CreditLine extends StatelessWidget {
  const CreditLine({super.key});
  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(text: AppConfig.creditPrefix, style: body(12, color: Colors.white, weight: FontWeight.w800)),
          TextSpan(text: AppConfig.creditName, style: game(14, color: C.gold)),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
      );
}

String two(int n) => n.toString().padLeft(2, '0');
String fmtTime(int s) => '${s ~/ 60}:${two(s % 60)}';

// ---------------------------------------------------------------- global confetti / fireworks layer
final GlobalKey<FxLayerState> fxKey = GlobalKey<FxLayerState>();

class _P {
  double x, y, vx, vy, g, s, r, vr;
  Color c;
  int life;
  final bool spark;
  _P(this.x, this.y, this.vx, this.vy, this.g, this.s, this.c, this.life, {this.spark = false, this.r = 0, this.vr = 0});
}

class FxLayer extends StatefulWidget {
  const FxLayer({super.key});
  @override
  State<FxLayer> createState() => FxLayerState();
}

class FxLayerState extends State<FxLayer> with SingleTickerProviderStateMixin {
  final List<_P> _ps = [];
  late final Ticker _ticker = createTicker(_tick);
  final _rand = math.Random();
  static const _cols = [Color(0xFFFFD447), Color(0xFFFF5A6E), Color(0xFF4FC3F7), Color(0xFF65C52B), Color(0xFFFF9A16), Color(0xFFB388FF), Colors.white];

  void _tick(Duration _) {
    for (final p in _ps) {
      p.life--;
      p.vy += p.g;
      p.x += p.vx;
      p.y += p.vy;
      p.r += p.vr;
      if (p.spark) {
        p.vx *= .97;
        p.vy *= .97;
      } else {
        p.vx *= .99;
      }
    }
    _ps.removeWhere((p) => p.life <= 0);
    if (_ps.isEmpty) _ticker.stop();
    setState(() {});
  }

  void _start() {
    if (!_ticker.isActive) _ticker.start();
  }

  void burst(Offset o, {int n = 60, double spread = 1}) {
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + (_rand.nextDouble() - .5) * 2.4 * spread;
      final v = 4 + _rand.nextDouble() * 7;
      _ps.add(_P(o.dx, o.dy, math.cos(a) * v, math.sin(a) * v, .18, 5 + _rand.nextDouble() * 6, _cols[i % _cols.length], 140, r: _rand.nextDouble() * 6, vr: (_rand.nextDouble() - .5) * .3));
    }
    _start();
  }

  void rain({int n = 140}) {
    final size = MediaQuery.sizeOf(context);
    for (var i = 0; i < n; i++) {
      _ps.add(_P(_rand.nextDouble() * size.width, -_rand.nextDouble() * size.height * .6, (_rand.nextDouble() - .5) * 2, 2 + _rand.nextDouble() * 3, .03, 5 + _rand.nextDouble() * 6, _cols[i % _cols.length], 380, r: _rand.nextDouble() * 6, vr: (_rand.nextDouble() - .5) * .3));
    }
    _start();
  }

  void firework(Offset o) {
    final col = _cols[_rand.nextInt(6)];
    for (var i = 0; i < 70; i++) {
      final a = math.pi * 2 * i / 70;
      final v = 2 + _rand.nextDouble() * 4.5;
      _ps.add(_P(o.dx, o.dy, math.cos(a) * v, math.sin(a) * v, .06, 2.6, col, 70 + _rand.nextInt(30), spark: true));
    }
    AudioService.instance.sfx('firework');
    _start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _FxPainter(_ps)));
}

class _FxPainter extends CustomPainter {
  final List<_P> ps;
  _FxPainter(this.ps);
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint();
    for (final p in ps) {
      final a = (p.life / 40).clamp(0.0, 1.0);
      if (p.spark) {
        paint.color = p.c.withOpacity(a * .3);
        c.drawCircle(Offset(p.x, p.y), p.s * 3, paint);
        paint.color = p.c.withOpacity(a);
        c.drawCircle(Offset(p.x, p.y), p.s, paint);
      } else {
        c.save();
        c.translate(p.x, p.y);
        c.rotate(p.r);
        paint.color = p.c.withOpacity(a);
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: p.s, height: p.s / 2), paint);
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

Offset centerOf(GlobalKey k) {
  final box = k.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return Offset.zero;
  return box.localToGlobal(box.size.center(Offset.zero));
}
