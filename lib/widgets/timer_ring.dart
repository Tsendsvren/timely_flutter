import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

class TimerRing extends StatelessWidget {
  final int elapsed, total;
  final double size;
  const TimerRing(
      {super.key, this.elapsed = 0, this.total = 1500, this.size = 220});

  @override
  Widget build(BuildContext context) {
    final ratio =
        total > 0 ? (elapsed / total).clamp(0.0, 1.0).toDouble() : 0.0;
    final left = (total - elapsed) < 0 ? 0 : total - elapsed;
    final mm = (left ~/ 60).toString().padLeft(2, '0');
    final ss = (left % 60).toString().padLeft(2, '0');
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
              size: Size.square(size),
              painter: _RingPainter(ratio, Theme.of(context).dividerColor)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$mm:$ss',
                  style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: textColor(context))),
              const Text('үлдсэн хугацаа',
                  style: TextStyle(color: C.mut, fontSize: 12.5)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double ratio;
  final Color trackColor;
  _RingPainter(this.ratio, this.trackColor);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 12;
    final center = Offset(size.width / 2, size.height / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = trackColor;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = C.pri;
    canvas.drawCircle(center, r, track);
    canvas.drawArc(Rect.fromCircle(center: center, radius: r), -math.pi / 2,
        2 * math.pi * ratio, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.ratio != ratio;
}
