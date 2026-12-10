// components/Avatar.jsx-ийн Dart хувилбар — CustomPainter-ээр зурсан cartoon муур.
// emotion: happy | excited | sad | shy | peek | sleepy | proud | comfort | tired
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/models.dart';

class _Pose {
  final double armL, armR, tail, earL, earR;
  final bool front;
  const _Pose(
      this.armL, this.armR, this.tail, this.earL, this.earR, this.front);
}

const Map<String, _Pose> _poses = {
  'happy': _Pose(8, -8, 0, 0, 0, false),
  'excited': _Pose(125, -125, -6, 0, 0, false),
  'sad': _Pose(-6, 6, -38, -20, 20, false),
  'shy': _Pose(180, -180, 0, -6, 6, true),
  'sleepy': _Pose(4, -4, -20, -10, 10, false),
  'peek': _Pose(180, -148, 6, -6, 14, true),
  'proud': _Pose(38, -38, 12, 0, 0, false),
  'comfort': _Pose(100, -100, -10, -8, 8, false),
  'tired': _Pose(-4, 4, -34, -18, 18, false),
  // Timo-ийн нэмэлт сэтгэл хөдлөл (Timely Mascot design sheet)
  'angry': _Pose(-4, 4, 18, 8, -8, false),
  'surprised': _Pose(42, -42, 14, 0, 0, false),
  'thinking': _Pose(8, -128, 4, 0, 6, false),
  'celebrate': _Pose(160, -160, -8, 0, 0, false),
  'wave': _Pose(8, -150, 6, 0, 0, false),
};

const Color _ink = Color(0xFF1B1B2F);
const Color _pink = Color(0xFFFFB6C8);
const Color _blush = Color(0xFFFF8FB1);

Color _shade(Color c, double amt) {
  int f(int v) {
    final x = amt < 0 ? v * (1 + amt) : v + (255 - v) * amt;
    return x.round().clamp(0, 255).toInt();
  }

  return Color.fromARGB(255, f((c.r * 255).round()), f((c.g * 255).round()),
      f((c.b * 255).round()));
}

class CatPainter extends CustomPainter {
  final Look look;
  final String emotion;
  final bool glow;
  final String? activity;
  const CatPainter({
    required this.look,
    this.emotion = 'happy',
    this.glow = false,
    this.activity,
  });

  Paint _fill(Color c, [double opacity = 1]) => Paint()
    ..style = PaintingStyle.fill
    ..color = c.withValues(alpha: opacity);

  Paint _stroke(Color c, double w, {double opacity = 1}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c.withValues(alpha: opacity);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    canvas.save();
    canvas.scale(s, s);

    final body = look.color ?? const Color(0xFF6F93EA);
    final dark = _shade(body, -0.2);
    final line = _shade(body, -0.45);
    final basePose = _poses[emotion] ?? _poses['happy']!;
    var armL = basePose.armL, armR = basePose.armR;
    if (activity != null && !basePose.front) {
      if (activity == 'study') {
        armL = -22;
        armR = 22;
      } else if (activity == 'cup') {
        armR = -35;
      }
    }
    final front = basePose.front;

    // ---- halo ----
    if (glow) {
      final rect = Rect.fromCircle(center: const Offset(60, 62), radius: 68);
      canvas.drawCircle(
        const Offset(60, 62),
        68,
        Paint()
          ..shader = const RadialGradient(colors: [
            Color(0xD9FFE58A),
            Color(0x59FFD76A),
            Color(0x00FFD76A),
          ], stops: [
            0,
            0.6,
            1
          ]).createShader(rect),
      );
      for (final p in const [
        Offset(10, 26),
        Offset(110, 16),
        Offset(114, 72),
        Offset(6, 80),
        Offset(60, -4)
      ]) {
        _spark(canvas, p);
      }
    }

    // ---- shadow ----
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(60, 115), width: 64, height: 7.6),
        _fill(_ink, 0.1));

    // ---- tail ----
    canvas.save();
    canvas.translate(42, 98);
    canvas.rotate(basePose.tail * math.pi / 180);
    canvas.translate(-42, -98);
    final tail = Path()
      ..moveTo(42, 98)
      ..cubicTo(16, 101, 5, 80, 16, 62);
    canvas.drawPath(tail, _stroke(line, 13));
    canvas.drawPath(tail, _stroke(body, 10));
    canvas.drawCircle(const Offset(16, 62), 6.2, _fill(Colors.white));
    canvas.drawCircle(const Offset(16, 62), 6.2, _stroke(line, 1.5));
    canvas.restore();

    // ---- legs ----
    for (final pair in const [
      [46.0, 44.0],
      [74.0, 76.0]
    ]) {
      final lx = pair[0], fx = pair[1];
      final leg = RRect.fromRectAndRadius(
          Rect.fromLTWH(lx - 8, 92, 16, 15), const Radius.circular(8));
      canvas.drawRRect(leg, _fill(body));
      canvas.drawRRect(leg, _stroke(line, 1.5));
      final foot =
          Rect.fromCenter(center: Offset(fx, 109), width: 23, height: 12.4);
      canvas.drawOval(foot, _fill(Colors.white));
      canvas.drawOval(foot, _stroke(line, 1.5));
      for (final t in [
        Offset(fx - 5, 110.5),
        Offset(fx, 112),
        Offset(fx + 5, 110.5)
      ]) {
        canvas.drawCircle(t, 1.6, _fill(_pink));
      }
    }

    // ---- body ----
    final bodyPath = Path()
      ..moveTo(40, 64)
      ..cubicTo(32, 84, 34, 101, 60, 101)
      ..cubicTo(86, 101, 88, 84, 80, 64)
      ..close();
    canvas.drawPath(bodyPath, _fill(body));
    canvas.drawPath(bodyPath, _stroke(line, 1.5));
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(60, 85), width: 29, height: 27),
        _fill(Colors.white, 0.95));

    // ---- activity props ----
    if (activity == 'study' && !front) _book(canvas);
    if (activity == 'cup' && !front) _cup(canvas);

    // ---- arms (нүд дарахгүй үед биеийн урд) ----
    if (!front) _arms(canvas, armL, armR, body, line, front);

    // ---- head ----
    _ear(canvas, basePose.earL, const Offset(31, 38), body, line, left: true);
    _ear(canvas, basePose.earR, const Offset(89, 38), body, line, left: false);
    for (final pts in const [
      [Offset(27, 49), Offset(17, 54.5), Offset(28, 60)],
      [Offset(93, 49), Offset(103, 54.5), Offset(92, 60)],
    ]) {
      final p = Path()..addPolygon(pts, true);
      canvas.drawPath(p, _fill(body));
      canvas.drawPath(p, _stroke(line, 1.5));
    }
    final head =
        Rect.fromCenter(center: const Offset(60, 48), width: 72, height: 62);
    canvas.drawOval(head, _fill(body));
    canvas.drawOval(head, _stroke(line, 1.5));
    final stripe = _stroke(dark, 2.4);
    canvas.drawLine(const Offset(60, 19), const Offset(60, 26), stripe);
    canvas.drawLine(const Offset(51.5, 20.5), const Offset(53, 26.5), stripe);
    canvas.drawLine(const Offset(68.5, 20.5), const Offset(67, 26.5), stripe);

    final cheekOp = (emotion == 'shy' || emotion == 'peek') ? 0.95 : 0.7;
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(32, 57), width: 13, height: 7.2),
        _fill(_blush, cheekOp));
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(88, 57), width: 13, height: 7.2),
        _fill(_blush, cheekOp));

    _eyes(canvas, body, dark);

    final nose = Path()
      ..addPolygon(
          const [Offset(56.6, 51.5), Offset(63.4, 51.5), Offset(60, 55)], true);
    canvas.drawPath(nose, _fill(const Color(0xFFFF6B95)));
    _mouth(canvas);

    final wh = _stroke(_ink, 1.5, opacity: 0.45);
    canvas.drawLine(const Offset(14, 47), const Offset(31, 52), wh);
    canvas.drawLine(const Offset(13, 57), const Offset(31, 57.5), wh);
    canvas.drawLine(const Offset(106, 47), const Offset(89, 52), wh);
    canvas.drawLine(const Offset(107, 57), const Offset(89, 57.5), wh);

    // ---- shop items ----
    if (look.hat != null) {
      final h = look.hat!;
      final edge = _shade(h, -0.3);
      final dome = Path()
        ..moveTo(42, 20)
        ..cubicTo(42, 6, 78, 6, 78, 20)
        ..close();
      canvas.drawPath(dome, _fill(h));
      canvas.drawPath(dome, _stroke(edge, 1.2));
      final brim = RRect.fromRectAndRadius(
          const Rect.fromLTWH(35, 18, 50, 6.5), const Radius.circular(3.2));
      canvas.drawRRect(brim, _fill(h));
      canvas.drawRRect(brim, _stroke(edge, 1.2));
    }
    if (look.crown) {
      final crown = Path()
        ..addPolygon(const [
          Offset(42, 23),
          Offset(47, 6),
          Offset(54, 16),
          Offset(60, 3),
          Offset(66, 16),
          Offset(73, 6),
          Offset(78, 23),
        ], true);
      canvas.drawPath(crown, _fill(const Color(0xFFF5A524)));
      canvas.drawPath(crown, _stroke(const Color(0xFFC98211), 1.2));
    }
    if (look.glasses) {
      for (final x in [32.0, 64.0]) {
        final r = RRect.fromRectAndRadius(
            Rect.fromLTWH(x, 37.5, 24, 16), const Radius.circular(6.5));
        canvas.drawRRect(r, _fill(_ink, 0.88));
        canvas.drawRRect(r, _stroke(_ink, 2.5));
      }
      canvas.drawLine(
          const Offset(56, 45), const Offset(64, 45), _stroke(_ink, 3));
    }

    // ---- нүд дарахад гар нүүрний урд ----
    if (front) _arms(canvas, armL, armR, body, line, front);

    if (emotion == 'celebrate') {
      for (final sp in const [
        Offset(12, 20),
        Offset(108, 14),
        Offset(112, 66),
        Offset(8, 70),
        Offset(60, 2)
      ]) {
        _spark(canvas, sp);
      }
    }
    if (emotion == 'thinking') {
      _mark(canvas, '?', const Offset(96, 8), const Color(0xFF7C5CFC));
    }
    if (emotion == 'surprised') {
      _mark(canvas, '!', const Offset(98, 8), const Color(0xFFFF6FA5));
    }
    if (emotion == 'angry') {
      _mark(canvas, '💢', const Offset(92, 6), const Color(0xFFEF4444));
    }

    if (emotion == 'comfort') {
      final heart = Path()
        ..moveTo(0, 3)
        ..cubicTo(-7, -3, -3, -9, 0, -5)
        ..cubicTo(3, -9, 7, -3, 0, 3)
        ..close();
      canvas.save();
      canvas.translate(101, 22);
      canvas.drawPath(heart, _fill(const Color(0xFFFF7BA5)));
      canvas.restore();
    }

    canvas.restore();
  }

  void _mark(Canvas canvas, String t, Offset o, Color c) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style:
              TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o);
  }

  void _spark(Canvas canvas, Offset p) {
    final path = Path()
      ..moveTo(p.dx, p.dy - 6)
      ..quadraticBezierTo(p.dx + 0.8, p.dy - 0.8, p.dx + 6, p.dy)
      ..quadraticBezierTo(p.dx + 0.8, p.dy + 0.8, p.dx, p.dy + 6)
      ..quadraticBezierTo(p.dx - 0.8, p.dy + 0.8, p.dx - 6, p.dy)
      ..quadraticBezierTo(p.dx - 0.8, p.dy - 0.8, p.dx, p.dy - 6)
      ..close();
    canvas.drawPath(path, _fill(const Color(0xFFFFC93C)));
  }

  void _arms(Canvas canvas, double armL, double armR, Color body, Color line,
      bool front) {
    void arm(Offset sh, double deg, int side) {
      canvas.save();
      if (front) canvas.translate(side * 3.0, -8);
      canvas.translate(sh.dx, sh.dy);
      canvas.rotate(deg * math.pi / 180);
      const len = 28.0;
      canvas.drawLine(
          Offset.zero, const Offset(0, len - 6), _stroke(line, 12.5));
      canvas.drawLine(
          Offset.zero, const Offset(0, len - 6), _stroke(body, 9.5));
      canvas.drawCircle(const Offset(0, len - 4), 6.8, _fill(Colors.white));
      canvas.drawCircle(const Offset(0, len - 4), 6.8, _stroke(line, 1.5));
      final f = _stroke(line, 1, opacity: 0.7);
      canvas.drawLine(
          const Offset(-2.3, len - 2.5), const Offset(-2.3, len - 0.1), f);
      canvas.drawLine(
          const Offset(2.3, len - 2.5), const Offset(2.3, len - 0.1), f);
      canvas.restore();
    }

    arm(const Offset(42, 76), armL, 1);
    arm(const Offset(78, 76), armR, -1);
  }

  void _ear(Canvas canvas, double deg, Offset origin, Color body, Color line,
      {required bool left}) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(deg * math.pi / 180);
    canvas.translate(-origin.dx, -origin.dy);
    final outer = Path();
    final inner = Path();
    if (left) {
      outer
        ..moveTo(24, 44)
        ..cubicTo(12, 34, 16, 8, 38, 20)
        ..cubicTo(44, 24, 32, 40, 24, 44)
        ..close();
      inner
        ..moveTo(23, 37)
        ..cubicTo(18.5, 30, 21.5, 17, 34.5, 24.5)
        ..close();
    } else {
      outer
        ..moveTo(96, 44)
        ..cubicTo(108, 34, 104, 8, 82, 20)
        ..cubicTo(76, 24, 88, 40, 96, 44)
        ..close();
      inner
        ..moveTo(97, 37)
        ..cubicTo(101.5, 30, 98.5, 17, 85.5, 24.5)
        ..close();
    }
    canvas.drawPath(outer, _fill(body));
    canvas.drawPath(outer, _stroke(line, 1.5));
    canvas.drawPath(inner, _fill(_pink));
    canvas.restore();
  }

  void _eyes(Canvas canvas, Color body, Color dark) {
    void roundEyes({double cy = 46, double ry = 8.5}) {
      canvas.drawOval(
          Rect.fromCenter(center: Offset(44, cy), width: 15, height: ry * 2),
          _fill(_ink));
      canvas.drawOval(
          Rect.fromCenter(center: Offset(76, cy), width: 15, height: ry * 2),
          _fill(_ink));
    }

    void shine(double dy, double r1) {
      final w = _fill(Colors.white);
      canvas.drawCircle(Offset(41.5, 42.5 + dy), r1, w);
      canvas.drawCircle(Offset(46.5, 49 + dy), 1.5, w);
      canvas.drawCircle(Offset(73.5, 42.5 + dy), r1, w);
      canvas.drawCircle(Offset(78.5, 49 + dy), 1.5, w);
    }

    void arcs(double mid) {
      final p = _stroke(_ink, 3.4);
      canvas.drawPath(
          Path()
            ..moveTo(36.5, 49)
            ..quadraticBezierTo(44, mid, 51.5, 49),
          p);
      canvas.drawPath(
          Path()
            ..moveTo(68.5, 49)
            ..quadraticBezierTo(76, mid, 83.5, 49),
          p);
    }

    void brows() {
      final b = _stroke(_ink, 2.2);
      canvas.drawLine(const Offset(37, 36), const Offset(50, 33.5), b);
      canvas.drawLine(const Offset(83, 36), const Offset(70, 33.5), b);
    }

    switch (emotion) {
      case 'excited':
      case 'proud':
      case 'celebrate':
        arcs(38);
        break;
      case 'angry':
        roundEyes(cy: 47, ry: 7.5);
        shine(1, 2.6);
        final ab = _stroke(_ink, 2.8);
        canvas.drawLine(const Offset(36, 32), const Offset(51, 38), ab);
        canvas.drawLine(const Offset(84, 32), const Offset(69, 38), ab);
        break;
      case 'surprised':
        roundEyes(cy: 46, ry: 10.5);
        shine(-1, 3.8);
        final sb = _stroke(_ink, 2.2);
        canvas.drawLine(const Offset(37, 30), const Offset(50, 28.5), sb);
        canvas.drawLine(const Offset(83, 30), const Offset(70, 28.5), sb);
        break;
      case 'thinking':
        roundEyes();
        shine(-2.5, 3);
        final tb = _stroke(_ink, 2.2);
        canvas.drawLine(const Offset(37, 34), const Offset(50, 30.5), tb);
        canvas.drawLine(const Offset(70, 35), const Offset(83, 35), tb);
        break;
      case 'sad':
        roundEyes(cy: 47, ry: 8);
        shine(1, 3.6);
        final b = _stroke(_ink, 2.4);
        canvas.drawLine(const Offset(36, 37), const Offset(51, 32), b);
        canvas.drawLine(const Offset(84, 37), const Offset(69, 32), b);
        final tear = Path()
          ..moveTo(37, 56)
          ..quadraticBezierTo(33.4, 61.5, 37, 64)
          ..quadraticBezierTo(40.6, 61.5, 37, 56)
          ..close();
        canvas.drawPath(tear, _fill(const Color(0xFF7DD3FC)));
        break;
      case 'sleepy':
        final p = _stroke(_ink, 3.2);
        canvas.drawPath(
            Path()
              ..moveTo(37, 46)
              ..quadraticBezierTo(44, 53, 51, 46),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(69, 46)
              ..quadraticBezierTo(76, 53, 83, 46),
            p);
        break;
      case 'comfort':
        roundEyes();
        shine(0, 3);
        brows();
        break;
      case 'tired':
        roundEyes();
        final w = _fill(Colors.white);
        canvas.drawCircle(const Offset(46.5, 49.5), 1.8, w);
        canvas.drawCircle(const Offset(78.5, 49.5), 1.8, w);
        final lids = Path()
          ..addPolygon(const [
            Offset(34.5, 35),
            Offset(53.5, 35),
            Offset(53.5, 45),
            Offset(34.5, 48.8)
          ], true)
          ..addPolygon(const [
            Offset(66.5, 35),
            Offset(85.5, 35),
            Offset(85.5, 48.8),
            Offset(66.5, 45)
          ], true);
        canvas.drawPath(lids, _fill(body));
        final lp = _stroke(_ink, 1.8);
        canvas.drawLine(const Offset(35.5, 48.4), const Offset(52.5, 44.8), lp);
        canvas.drawLine(const Offset(67.5, 44.8), const Offset(84.5, 48.4), lp);
        final bag = _stroke(dark, 1.6, opacity: 0.55);
        canvas.drawPath(
            Path()
              ..moveTo(38, 58)
              ..quadraticBezierTo(44, 60.5, 50, 58),
            bag);
        canvas.drawPath(
            Path()
              ..moveTo(70, 58)
              ..quadraticBezierTo(76, 60.5, 82, 58),
            bag);
        break;
      default: // happy, shy, peek
        roundEyes();
        shine(0, 3);
    }
  }

  void _mouth(Canvas canvas) {
    final p = _stroke(_ink, 2);
    Path q(double x1, double y1, double cx, double cy, double x2, double y2) =>
        Path()
          ..moveTo(x1, y1)
          ..quadraticBezierTo(cx, cy, x2, y2);

    switch (emotion) {
      case 'excited':
        final m = Path()
          ..moveTo(51, 57)
          ..quadraticBezierTo(60, 72, 69, 57)
          ..close();
        canvas.drawPath(m, _fill(const Color(0xFFB83257)));
        canvas.drawPath(m, _stroke(_ink, 1.8));
        canvas.drawPath(
            Path()
              ..moveTo(55.5, 64)
              ..quadraticBezierTo(60, 69, 64.5, 64)
              ..quadraticBezierTo(60, 61.5, 55.5, 64)
              ..close(),
            _fill(_blush));
        break;
      case 'sad':
        canvas.drawPath(q(50, 63, 60, 55, 70, 63), p);
        break;
      case 'shy':
      case 'peek':
        canvas.drawPath(q(54, 58, 60, 63, 66, 58), p);
        break;
      case 'sleepy':
        canvas.drawPath(q(55, 58.5, 60, 62, 65, 58.5), p);
        break;
      case 'proud':
        canvas.drawPath(q(51, 57, 60, 67, 69, 57), p);
        break;
      case 'comfort':
        canvas.drawPath(q(53, 58, 60, 64, 67, 58), p);
        break;
      case 'angry':
        canvas.drawPath(q(52, 61, 60, 56, 68, 61), p);
        break;
      case 'thinking':
        canvas.drawPath(q(54, 58, 60, 61, 66, 57), p);
        break;
      case 'celebrate':
        final cm = Path()
          ..moveTo(51, 57)
          ..quadraticBezierTo(60, 72, 69, 57)
          ..close();
        canvas.drawPath(cm, _fill(const Color(0xFFB83257)));
        canvas.drawPath(cm, _stroke(_ink, 1.8));
        break;
      case 'surprised':
      case 'tired':
        final o = Rect.fromCenter(
            center: const Offset(60, 60.5), width: 6.4, height: 8);
        canvas.drawOval(o, _fill(const Color(0xFFB83257)));
        canvas.drawOval(o, _stroke(_ink, 1.6));
        break;
      default:
        canvas.drawPath(
            Path()
              ..moveTo(60, 54.5)
              ..quadraticBezierTo(54, 61, 48, 57.5),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(60, 54.5)
              ..quadraticBezierTo(66, 61, 72, 57.5),
            p);
    }
  }

  void _book(Canvas canvas) {
    final cover = RRect.fromRectAndRadius(
        const Rect.fromLTWH(39, 80, 42, 22), const Radius.circular(3));
    canvas.drawRRect(cover, _fill(const Color(0xFFE8A33D)));
    canvas.drawRRect(cover, _stroke(_ink, 1.5));
    final pages = Path()
      ..moveTo(42, 82.5)
      ..quadraticBezierTo(51, 78.5, 60, 82.5)
      ..quadraticBezierTo(69, 78.5, 78, 82.5)
      ..lineTo(78, 99.5)
      ..quadraticBezierTo(69, 95.5, 60, 99.5)
      ..quadraticBezierTo(51, 95.5, 42, 99.5)
      ..close();
    canvas.drawPath(pages, _fill(const Color(0xFFFFF6D6)));
    canvas.drawPath(pages, _stroke(_ink, 1.2));
    canvas.drawLine(
        const Offset(60, 82.5), const Offset(60, 99.5), _stroke(_ink, 1.2));
  }

  void _cup(Canvas canvas) {
    final handle = Path()
      ..moveTo(97, 90)
      ..quadraticBezierTo(103, 90, 103, 96)
      ..quadraticBezierTo(103, 101, 97, 101);
    canvas.drawPath(handle, _stroke(_ink, 1.8));
    final cup = RRect.fromRectAndRadius(
        const Rect.fromLTWH(85, 86, 13, 15), const Radius.circular(3));
    canvas.drawRRect(cup, _fill(Colors.white));
    canvas.drawRRect(cup, _stroke(_ink, 1.5));
    final top = Rect.fromCenter(
        center: const Offset(91.5, 86.5), width: 13, height: 3.6);
    canvas.drawOval(top, _fill(const Color(0xFF8B5E3C)));
    canvas.drawOval(top, _stroke(_ink, 1));
  }

  @override
  bool shouldRepaint(CatPainter old) =>
      old.emotion != emotion ||
      old.glow != glow ||
      old.activity != activity ||
      old.look.color != look.color ||
      old.look.hat != look.hat ||
      old.look.glasses != look.glasses ||
      old.look.crown != look.crown;
}

/// Муур аватар. `animate: true` үед зөөлөн дээш доош хөдөлнө.
class CatAvatar extends StatefulWidget {
  final List<ShopItem> items;
  final Look? lookOverride;
  final String emotion;
  final double size;
  final bool animate;
  final bool glow;
  final String? activity;
  const CatAvatar({
    super.key,
    this.items = const [],
    this.lookOverride,
    this.emotion = 'happy',
    this.size = 120,
    this.animate = false,
    this.glow = false,
    this.activity,
  });

  @override
  State<CatAvatar> createState() => _CatAvatarState();
}

class _CatAvatarState extends State<CatAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));
    if (widget.animate) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(CatAvatar old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.lookOverride ?? Look.of(widget.items);
    final paint = CustomPaint(
      size: Size.square(widget.size),
      painter: CatPainter(
          look: look,
          emotion: widget.emotion,
          glow: widget.glow,
          activity: widget.activity),
    );
    return Semantics(
      label: 'Timely аватар (муур)',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: widget.animate
            ? AnimatedBuilder(
                animation: _c,
                builder: (_, child) => Transform.translate(
                    offset: Offset(
                        0,
                        -widget.size *
                            0.02 *
                            Curves.easeInOut.transform(_c.value)),
                    child: child),
                child: paint,
              )
            : paint,
      ),
    );
  }
}
