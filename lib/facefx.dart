import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:image/image.dart' as img;

/// 얼굴 필터(초록 마녀): 두 손으로 만든 포털 안에서만 얼굴이 바뀌고,
/// 포털을 얼굴 위에서 아래로 쓸어내리면 바뀐 채로 고정(다시 쓸어내리면 풀림).
/// 좌표는 모두 정규화(가로·세로 0~1).

class FaceShape {
  final List<Offset> face, leftEye, rightEye, lips;
  final double eyeY, chinY, cx;
  const FaceShape(this.face, this.leftEye, this.rightEye, this.lips, this.eyeY, this.chinY, this.cx);

  FaceShape map(Offset Function(double x, double y) m) {
    List<Offset> mm(List<Offset> l) => [for (final p in l) m(p.dx, p.dy)];
    final e = m(cx, eyeY), c = m(cx, chinY);
    return FaceShape(mm(face), mm(leftEye), mm(rightEye), mm(lips), e.dy, c.dy, e.dx);
  }
}

FaceShape? shapeOf(Face f, double w, double h) {
  List<Offset> pts(FaceContourType t) => [for (final p in f.contours[t]?.points ?? const <math.Point<int>>[]) Offset(p.x / w, p.y / h)];
  final face = pts(FaceContourType.face);
  if (face.length < 10) return null;
  final le = pts(FaceContourType.leftEye), re = pts(FaceContourType.rightEye);
  final lips = [...pts(FaceContourType.upperLipTop), ...pts(FaceContourType.lowerLipBottom).reversed];
  final eyes = [...le, ...re];
  final eyeY = eyes.isEmpty ? face.map((p) => p.dy).reduce(math.min) + 0.1 : eyes.map((p) => p.dy).reduce((a, b) => a + b) / eyes.length;
  final chinY = face.map((p) => p.dy).reduce(math.max);
  final cx = face.map((p) => p.dx).reduce((a, b) => a + b) / face.length;
  return FaceShape(face, le, re, lips, eyeY, chinY, cx);
}

/// 두 손(손목·검지·새끼·엄지) 사이의 포털. 손이 둘 다 보여야 한다. w,h = 바로 세운 영상 크기.
Rect? portalOf(Pose pose, double w, double h) {
  List<PoseLandmark> hand(List<PoseLandmarkType> ts) => [for (final t in ts) ?pose.landmarks[t]].where((l) => l.likelihood > 0.45).toList();
  final a = hand(const [PoseLandmarkType.leftWrist, PoseLandmarkType.leftIndex, PoseLandmarkType.leftPinky, PoseLandmarkType.leftThumb]);
  final b = hand(const [PoseLandmarkType.rightWrist, PoseLandmarkType.rightIndex, PoseLandmarkType.rightPinky, PoseLandmarkType.rightThumb]);
  if (a.length < 2 || b.length < 2) return null;
  double ax = a.map((l) => l.x).reduce((p, q) => p + q) / a.length, bx = b.map((l) => l.x).reduce((p, q) => p + q) / b.length;
  final ys = [...a, ...b].map((l) => l.y);
  final top = ys.reduce(math.min), bottom = ys.reduce(math.max);
  final handLen = math.max(bottom - top, (ax - bx).abs() * 0.35);
  final left = math.min(ax, bx), right = math.max(ax, bx);
  if (right - left < w * 0.12) return null; // 손이 너무 붙어 있으면 포털 아님
  // 손가락 끝은 검지 관절보다 위에 있으니 위로 넓힌다.
  return Rect.fromLTRB(left / w, (top - handLen * 0.55) / h, right / w, (bottom + handLen * 0.1) / h);
}

/// 쓸어내리기 판정: 포털 가운데가 눈 위 → 턱 아래로 지나가면 한 번.
class Sweep {
  bool _armed = false;
  bool locked = false;

  /// true면 이번에 바뀜.
  bool update(Rect? portal, FaceShape? s) {
    if (portal == null || s == null) return false;
    final covers = portal.left < s.cx && portal.right > s.cx;
    if (!covers) return false;
    final cy = portal.center.dy;
    if (cy < s.eyeY) _armed = true;
    if (_armed && cy > s.chinY) {
      _armed = false;
      locked = !locked;
      return true;
    }
    return false;
  }
}

const witchSkin = Color(0xFF7FB069);
const witchLip = Color(0xFF1E2B1A);

/// 미리보기 위에 그리는 초록 마녀 + 포털 테두리. 좌표는 상자 픽셀.
class WitchPainter extends CustomPainter {
  final FaceShape? shape; // 상자 정규화
  final Rect? portal; // 상자 정규화
  final bool locked;
  WitchPainter(this.shape, this.portal, this.locked);

  @override
  void paint(Canvas c, Size s) {
    Offset px(Offset p) => Offset(p.dx * s.width, p.dy * s.height);
    final pr = portal == null ? null : Rect.fromLTRB(portal!.left * s.width, portal!.top * s.height, portal!.right * s.width, portal!.bottom * s.height);
    final sh = shape;
    if (sh != null && (locked || pr != null)) {
      c.save();
      if (!locked && pr != null) c.clipRect(pr);
      final face = Path()..addPolygon([for (final p in sh.face) px(p)], true);
      // 피부: 색만 초록으로(밝기는 그대로) + 살짝 덧칠
      c.drawPath(
        face,
        Paint()
          ..color = witchSkin
          ..blendMode = BlendMode.color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      c.drawPath(
        face,
        Paint()
          ..color = witchSkin.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      for (final eye in [sh.leftEye, sh.rightEye]) {
        if (eye.length < 4) continue;
        final e = [for (final p in eye) px(p)];
        final path = Path()..addPolygon(e, true);
        c.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.95)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
        );
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = Colors.black87,
        );
        // 속눈썹: 눈 윗선에서 바깥 위로
        final cx = e.map((p) => p.dx).reduce((a, b) => a + b) / e.length, cy = e.map((p) => p.dy).reduce((a, b) => a + b) / e.length;
        final ew = e.map((p) => p.dx).reduce(math.max) - e.map((p) => p.dx).reduce(math.min);
        final lash = Paint()
          ..color = Colors.black
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (final p in e.where((p) => p.dy <= cy)) {
          final d = (p - Offset(cx, cy + ew * 0.3));
          final n = d / d.distance;
          c.drawLine(p, p + n * ew * 0.32, lash);
        }
        for (final p in e.where((p) => p.dy > cy + ew * 0.05)) {
          final d = (p - Offset(cx, cy - ew * 0.2));
          final n = d / d.distance;
          c.drawLine(p, p + n * ew * 0.22, lash..strokeWidth = 1.5);
        }
      }
      if (sh.lips.length >= 6) {
        c.drawPath(
          Path()..addPolygon([for (final p in sh.lips) px(p)], true),
          Paint()
            ..color = witchLip.withValues(alpha: 0.85)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
        );
      }
      // 뺨의 점
      if (sh.leftEye.isNotEmpty) {
        final e = sh.leftEye.map(px).toList();
        final ex = e.map((p) => p.dx).reduce((a, b) => a + b) / e.length, ey = e.map((p) => p.dy).reduce((a, b) => a + b) / e.length;
        final fh = (sh.chinY - sh.eyeY) * s.height;
        c.drawCircle(Offset(ex, ey + fh * 0.55), math.max(2, fh * 0.03), Paint()..color = Colors.black87);
      }
      c.restore();
    }
    if (pr != null) {
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFF9CFF6B).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      final rr = RRect.fromRectAndRadius(pr, const Radius.circular(18));
      c.drawRRect(rr, glow);
      c.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white70,
      );
    }
  }

  @override
  bool shouldRepaint(WitchPainter o) => true;
}

// ---------------- 사진에 입히기 (현상 isolate) ----------------

/// 사진 위 초록 마녀. 좌표는 바로 세운 사진 정규화. clip이 있으면 그 안만.
class WitchJob {
  final List<FaceShape> faces;
  final Rect? clip;
  const WitchJob(this.faces, this.clip);
}

bool _inPoly(double x, double y, List<Offset> p) {
  var inside = false;
  for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
    if ((p[i].dy > y) != (p[j].dy > y) && x < (p[j].dx - p[i].dx) * (y - p[i].dy) / (p[j].dy - p[i].dy) + p[i].dx) inside = !inside;
  }
  return inside;
}

img.Image applyWitch(img.Image im, WitchJob j) {
  final w = im.width, h = im.height;
  for (final s in j.faces) {
    List<Offset> abs(List<Offset> l) => [for (final p in l) Offset(p.dx * w, p.dy * h)];
    final face = abs(s.face), le = abs(s.leftEye), re = abs(s.rightEye), lips = abs(s.lips);
    final xs = face.map((p) => p.dx), ys = face.map((p) => p.dy);
    final x0 = xs.reduce(math.min).floor().clamp(0, w - 1), x1 = xs.reduce(math.max).ceil().clamp(0, w - 1);
    final y0 = ys.reduce(math.min).floor().clamp(0, h - 1), y1 = ys.reduce(math.max).ceil().clamp(0, h - 1);
    final clip = j.clip == null ? null : Rect.fromLTRB(j.clip!.left * w, j.clip!.top * h, j.clip!.right * w, j.clip!.bottom * h);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (clip != null && !clip.contains(Offset(x.toDouble(), y.toDouble()))) continue;
        if (!_inPoly(x + 0.5, y + 0.5, face)) continue;
        final p = im.getPixel(x, y);
        final l = (0.3 * p.r + 0.59 * p.g + 0.11 * p.b) / 255;
        if (le.length > 3 && _inPoly(x + 0.5, y + 0.5, le) || re.length > 3 && _inPoly(x + 0.5, y + 0.5, re)) {
          p
            ..r = 245
            ..g = 247
            ..b = 240;
        } else if (lips.length > 5 && _inPoly(x + 0.5, y + 0.5, lips)) {
          p
            ..r = 30 + l * 30
            ..g = 43 + l * 30
            ..b = 26 + l * 25;
        } else {
          p
            ..r = (witchSkin.r * 255 * (0.35 + 0.8 * l)).clamp(0, 255)
            ..g = (witchSkin.g * 255 * (0.35 + 0.8 * l)).clamp(0, 255)
            ..b = (witchSkin.b * 255 * (0.35 + 0.8 * l)).clamp(0, 255);
        }
      }
    }
    // 눈 테두리·속눈썹
    final ink = img.ColorRgb8(15, 15, 15);
    final th = math.max(1, (w / 500).round());
    for (final e in [le, re]) {
      if (e.length < 4) continue;
      for (var i = 0; i < e.length; i++) {
        final a = e[i], b = e[(i + 1) % e.length];
        img.drawLine(im, x1: a.dx.round(), y1: a.dy.round(), x2: b.dx.round(), y2: b.dy.round(), color: ink, thickness: th + 1, antialias: true);
      }
      final cx = e.map((p) => p.dx).reduce((a, b) => a + b) / e.length, cy = e.map((p) => p.dy).reduce((a, b) => a + b) / e.length;
      final ew = e.map((p) => p.dx).reduce(math.max) - e.map((p) => p.dx).reduce(math.min);
      for (final p in e.where((p) => p.dy <= cy)) {
        final d = p - Offset(cx, cy + ew * 0.3);
        final q = p + d / d.distance * ew * 0.32;
        img.drawLine(im, x1: p.dx.round(), y1: p.dy.round(), x2: q.dx.round(), y2: q.dy.round(), color: ink, thickness: th, antialias: true);
      }
    }
  }
  return im;
}

// ---------------- 포즈 찾기 ----------------

final _pose = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));

Future<Rect?> portalForInput(InputImage input, double w, double h) async {
  try {
    final poses = await _pose.processImage(input);
    for (final p in poses) {
      final r = portalOf(p, w, h);
      if (r != null) return r;
    }
  } catch (e) {
    debugPrint('포즈 찾기 실패: $e');
  }
  return null;
}

/// 정규화 Rect를 다른 좌표로.
Rect mapRect(Rect r, Offset Function(double x, double y) m) {
  final a = m(r.left, r.top), b = m(r.right, r.bottom);
  return Rect.fromPoints(a, b);
}

ui.Offset lerpO(ui.Offset a, ui.Offset b, double t) => a + (b - a) * t;
