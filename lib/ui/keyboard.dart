import 'package:flutter/material.dart';

import 'theme.dart';

/// Custom illustrated QWERTY keyboard — the native keyboard never opens during gameplay.
class GameKeyboard extends StatelessWidget {
  final void Function(String) onKey;
  final VoidCallback onDelete;
  const GameKeyboard({super.key, required this.onKey, required this.onDelete});

  static const rows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(5, 10, 5, 10 + bottom),
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1F5426), Color(0xFF163D1B)])),
      child: LayoutBuilder(builder: (context, box) {
        const gap = 5.0;
        final keyW = (box.maxWidth - gap * 9) / 10;
        final keyH = (keyW * 1.22).clamp(40.0, 58.0);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          for (var ri = 0; ri < rows.length; ri++) ...[
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < rows[ri].length; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                _Key(label: rows[ri][i], width: keyW, height: keyH, onTap: () => onKey(rows[ri][i])),
              ],
              if (ri == 2) ...[
                const SizedBox(width: gap),
                _Key(width: keyW * 1.6 + gap, height: keyH, delete: true, onTap: onDelete),
              ],
            ]),
            if (ri < 2) const SizedBox(height: 7),
          ],
        ]);
      }),
    );
  }
}

class _Key extends StatefulWidget {
  final String? label;
  final double width, height;
  final bool delete;
  final VoidCallback onTap;
  const _Key({this.label, required this.width, required this.height, this.delete = false, required this.onTap});
  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final grad = widget.delete
        ? const [Color(0xFFFFD45A), Color(0xFFFFA51F), Color(0xFFEE7A0C)]
        : const [Color(0xFF5ED04A), Color(0xFF2FA52B), Color(0xFF1F8A1F)];
    final shadow = widget.delete ? const Color(0xFF8A3A04) : const Color(0xFF0E4A0E);
    return Semantics(
      button: true,
      label: widget.delete ? 'Delete' : widget.label,
      child: Listener(
        // pointer-down for instant response (no tap delay)
        onPointerDown: (_) {
          setState(() => _down = true);
          widget.onTap();
        },
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 50),
          width: widget.width,
          height: widget.height,
          transform: Matrix4.translationValues(0, _down ? 4 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: grad),
            boxShadow: [
              BoxShadow(color: widget.delete ? const Color(0xFFC8600A) : const Color(0xFF187A18), offset: Offset(0, _down ? 0 : 2)),
              BoxShadow(color: shadow, offset: Offset(0, _down ? 0 : 4)),
              if (!_down) BoxShadow(color: Colors.black.withOpacity(.3), blurRadius: 6, offset: const Offset(0, 6)),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [Colors.white.withOpacity(.3), Colors.white.withOpacity(0)]),
          ),
          alignment: Alignment.center,
          child: widget.delete
              ? CustomPaint(size: Size(widget.height * .62, widget.height * .44), painter: _DelPainter())
              : Text(widget.label!, style: game(widget.height * .5).copyWith(shadows: const [Shadow(color: Color(0xFF0E4A0E), offset: Offset(0, 2))])),
        ),
      ),
    );
  }
}

class _DelPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final body = Path()
      ..moveTo(w * .3, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(w * .3, h)
      ..lineTo(0, h / 2)
      ..close();
    c.drawPath(body, Paint()..color = C.cream);
    c.drawPath(body, Paint()..color = const Color(0xFF8A3A04)..style = PaintingStyle.stroke..strokeWidth = 2);
    final x = Paint()..color = C.red..strokeWidth = 3.5..strokeCap = StrokeCap.round;
    c.drawLine(Offset(w * .5, h * .28), Offset(w * .8, h * .72), x);
    c.drawLine(Offset(w * .8, h * .28), Offset(w * .5, h * .72), x);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
