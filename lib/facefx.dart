import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_face_mesh_detection/google_mlkit_face_mesh_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:image/image.dart' as img;

import 'witch_mesh.dart';

/// 얼굴 필터(초록 마녀): 두 손으로 만든 포털 안에서만 얼굴이 바뀌고,
/// 포털을 얼굴 위에서 아래로 쓸어내리면 바뀐 채로 고정(다시 쓸어내리면 풀림).
/// 좌표는 모두 정규화(가로·세로 0~1).

class FaceShape {
  final List<Offset> face, leftEye, rightEye, lips;
  final double eyeY, chinY, cx;

  /// 얼굴 메시 468점(있을 때만, ML Kit face mesh = MediaPipe 번호).
  final List<Offset>? mesh;
  const FaceShape(this.face, this.leftEye, this.rightEye, this.lips, this.eyeY, this.chinY, this.cx, {this.mesh});

  factory FaceShape.fromMesh(List<Offset> m) {
    List<Offset> pick(List<int> idx) => [for (final i in idx) m[i]];
    final face = pick(meshOval), le = pick(meshLeftEye), re = pick(meshRightEye);
    final eyes = [...le, ...re];
    final eyeY = eyes.map((p) => p.dy).reduce((a, b) => a + b) / eyes.length;
    final chinY = face.map((p) => p.dy).reduce(math.max);
    final cx = face.map((p) => p.dx).reduce((a, b) => a + b) / face.length;
    return FaceShape(face, le, re, pick(meshLipsOut), eyeY, chinY, cx, mesh: m);
  }

  FaceShape map(Offset Function(double x, double y) m) {
    List<Offset> mm(List<Offset> l) => [for (final p in l) m(p.dx, p.dy)];
    final e = m(cx, eyeY), c = m(cx, chinY);
    return FaceShape(mm(face), mm(leftEye), mm(rightEye), mm(lips), e.dy, c.dy, e.dx, mesh: mesh == null ? null : mm(mesh!));
  }

  FaceShape lerpTo(FaceShape b, double t) {
    final m = mesh, n = b.mesh;
    if (m == null || n == null || m.length != n.length) return b;
    return FaceShape.fromMesh([for (var i = 0; i < m.length; i++) lerpO(m[i], n[i], t)]);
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

FaceShape? shapeOfMesh(FaceMesh m, double w, double h) {
  if (m.points.length < 468) return null;
  final pts = List<Offset>.filled(468, Offset.zero);
  for (final p in m.points) {
    if (p.index >= 0 && p.index < 468) pts[p.index] = Offset(p.x / w, p.y / h);
  }
  return FaceShape.fromMesh(pts);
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

const witchSkin = Color(0xFF3FAE5A);

// ---------------- 마녀 텍스처 (AI로 만든 초록 마녀 얼굴, assets/fx/witch.webp) ----------------

ui.Image? witchTex;
Uint8List? witchBytes;

Future<void> loadWitch() async {
  if (witchTex != null) return;
  final data = await rootBundle.load('assets/fx/witch.webp');
  witchBytes = data.buffer.asUint8List();
  final codec = await ui.instantiateImageCodec(witchBytes!);
  witchTex = (await codec.getNextFrame()).image;
}

Uint16List? _tris;
Uint16List get _meshTris => _tris ??= Uint16List.fromList(meshTris);

/// 미리보기 위에 그리는 초록 마녀 + 포털 테두리. 좌표는 상자 픽셀.
class WitchPainter extends CustomPainter {
  final FaceShape? shape; // 상자 정규화
  final Rect? portal; // 상자 정규화
  final bool locked;
  final ui.Image? tex;
  WitchPainter(this.shape, this.portal, this.locked, this.tex);

  @override
  void paint(Canvas c, Size s) {
    Offset px(Offset p) => Offset(p.dx * s.width, p.dy * s.height);
    final pr = portal == null ? null : Rect.fromLTRB(portal!.left * s.width, portal!.top * s.height, portal!.right * s.width, portal!.bottom * s.height);
    final sh = shape;
    if (sh != null && (locked || pr != null)) {
      c.save();
      if (!locked && pr != null) c.clipRRect(RRect.fromRectAndRadius(pr, const Radius.circular(18)));
      final t = tex;
      if (sh.mesh != null && t != null) {
        final tw = t.width.toDouble(), th = t.height.toDouble();
        final v = ui.Vertices.raw(
          VertexMode.triangles,
          Float32List.fromList([
            for (final p in sh.mesh!) ...[p.dx * s.width, p.dy * s.height],
          ]),
          textureCoordinates: Float32List.fromList([
            for (var i = 0; i < witchUV.length; i += 2) ...[witchUV[i] * tw, witchUV[i + 1] * th],
          ]),
          indices: _meshTris,
        );
        c.drawVertices(
          v,
          BlendMode.srcOver,
          Paint()
            ..shader = ImageShader(t, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage, filterQuality: FilterQuality.medium)
            ..filterQuality = FilterQuality.medium,
        );
      } else {
        // 메시가 없으면(iOS 등) 피부색만 초록으로
        c.drawPath(
          Path()..addPolygon([for (final p in sh.face) px(p)], true),
          Paint()
            ..color = witchSkin.withValues(alpha: 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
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

/// 사진 위 초록 마녀. 좌표는 바로 세운 사진 정규화. clip이 있으면 그 안만. tex = witch.webp 바이트.
class WitchJob {
  final List<FaceShape> faces;
  final Rect? clip;
  final Uint8List? tex;
  const WitchJob(this.faces, this.clip, this.tex);
}

bool _inPoly(double x, double y, List<Offset> p) {
  var inside = false;
  for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
    if ((p[i].dy > y) != (p[j].dy > y) && x < (p[j].dx - p[i].dx) * (y - p[i].dy) / (p[j].dy - p[i].dy) + p[i].dx) inside = !inside;
  }
  return inside;
}

/// 텍스처 이중선형 샘플 (r,g,b,a 0~1).
(double, double, double, double) _sample(img.Image t, double x, double y) {
  x = x.clamp(0, t.width - 1.001);
  y = y.clamp(0, t.height - 1.001);
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  final a = t.getPixel(x0, y0), b = t.getPixel(x0 + 1, y0), c = t.getPixel(x0, y0 + 1), d = t.getPixel(x0 + 1, y0 + 1);
  double mix(num p, num q, num r, num s) => ((p * (1 - fx) + q * fx) * (1 - fy) + (r * (1 - fx) + s * fx) * fy) / 255;
  return (mix(a.r, b.r, c.r, d.r), mix(a.g, b.g, c.g, d.g), mix(a.b, b.b, c.b, d.b), mix(a.a, b.a, c.a, d.a));
}

img.Image applyWitch(img.Image im, WitchJob j) {
  final w = im.width, h = im.height;
  final clip = j.clip == null ? null : Rect.fromLTRB(j.clip!.left * w, j.clip!.top * h, j.clip!.right * w, j.clip!.bottom * h);
  final tex = j.tex == null ? null : img.decodeImage(j.tex!);
  for (final s in j.faces) {
    if (s.mesh != null && tex != null) {
      _paintMesh(im, s.mesh!, tex, clip);
      continue;
    }
    // 메시 없음: 피부만 초록 톤
    final face = [for (final p in s.face) Offset(p.dx * w, p.dy * h)];
    final xs = face.map((p) => p.dx), ys = face.map((p) => p.dy);
    final x0 = xs.reduce(math.min).floor().clamp(0, w - 1), x1 = xs.reduce(math.max).ceil().clamp(0, w - 1);
    final y0 = ys.reduce(math.min).floor().clamp(0, h - 1), y1 = ys.reduce(math.max).ceil().clamp(0, h - 1);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (clip != null && !clip.contains(Offset(x.toDouble(), y.toDouble()))) continue;
        if (!_inPoly(x + 0.5, y + 0.5, face)) continue;
        final p = im.getPixel(x, y);
        final l = (0.3 * p.r + 0.59 * p.g + 0.11 * p.b) / 255;
        p
          ..r = (witchSkin.r * 255 * (0.35 + 0.8 * l)).clamp(0, 255)
          ..g = (witchSkin.g * 255 * (0.35 + 0.8 * l)).clamp(0, 255)
          ..b = (witchSkin.b * 255 * (0.35 + 0.8 * l)).clamp(0, 255);
      }
    }
  }
  return im;
}

/// 삼각형마다 텍스처를 얼굴 메시에 맞춰 붙인다(원래 피부의 밝기 변화는 살짝 남김).
void _paintMesh(img.Image im, List<Offset> mesh, img.Image tex, Rect? clip) {
  final w = im.width, h = im.height;
  final tw = tex.width.toDouble(), th = tex.height.toDouble();
  final px = [for (final p in mesh) Offset(p.dx * w, p.dy * h)];
  // 피부 평균 밝기(뺨·이마 몇 점) — 그늘·하이라이트를 조금 살린다
  double lum(Offset p) {
    final c = im.getPixel(p.dx.round().clamp(0, w - 1), p.dy.round().clamp(0, h - 1));
    return (0.3 * c.r + 0.59 * c.g + 0.11 * c.b) / 255;
  }

  final ref = [50, 280, 151, 205, 425].map((i) => lum(px[i])).reduce((a, b) => a + b) / 5;
  for (var t = 0; t < meshTris.length; t += 3) {
    final ia = meshTris[t], ib = meshTris[t + 1], ic = meshTris[t + 2];
    final a = px[ia], b = px[ib], c = px[ic];
    final den = (b.dy - c.dy) * (a.dx - c.dx) + (c.dx - b.dx) * (a.dy - c.dy);
    if (den.abs() < 1e-6) continue;
    final x0 = math.max(0, [a.dx, b.dx, c.dx].reduce(math.min).floor()), x1 = math.min(w - 1, [a.dx, b.dx, c.dx].reduce(math.max).ceil());
    final y0 = math.max(0, [a.dy, b.dy, c.dy].reduce(math.min).floor()), y1 = math.min(h - 1, [a.dy, b.dy, c.dy].reduce(math.max).ceil());
    final ua = witchUV[ia * 2] * tw, va = witchUV[ia * 2 + 1] * th;
    final ub = witchUV[ib * 2] * tw, vb = witchUV[ib * 2 + 1] * th;
    final uc = witchUV[ic * 2] * tw, vc = witchUV[ic * 2 + 1] * th;
    for (var y = y0; y <= y1; y++) {
      final fy = y + 0.5;
      for (var x = x0; x <= x1; x++) {
        final fx = x + 0.5;
        final l1 = ((b.dy - c.dy) * (fx - c.dx) + (c.dx - b.dx) * (fy - c.dy)) / den;
        final l2 = ((c.dy - a.dy) * (fx - c.dx) + (a.dx - c.dx) * (fy - c.dy)) / den;
        final l3 = 1 - l1 - l2;
        if (l1 < -1e-4 || l2 < -1e-4 || l3 < -1e-4) continue;
        if (clip != null && !clip.contains(Offset(fx, fy))) continue;
        final (r, g, bb, al) = _sample(tex, l1 * ua + l2 * ub + l3 * uc, l1 * va + l2 * vb + l3 * vc);
        if (al <= 0.003) continue;
        final p = im.getPixel(x, y);
        final l = (0.3 * p.r + 0.59 * p.g + 0.11 * p.b) / 255;
        final shade = (0.7 + 0.3 * (ref > 0.02 ? l / ref : 1)).clamp(0.55, 1.25);
        p
          ..r = (p.r * (1 - al) + (r * 255 * shade).clamp(0, 255) * al)
          ..g = (p.g * (1 - al) + (g * 255 * shade).clamp(0, 255) * al)
          ..b = (p.b * (1 - al) + (bb * 255 * shade).clamp(0, 255) * al);
      }
    }
  }
}

// ---------------- 포즈 찾기 ----------------

final _pose = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));

final _meshLive = FaceMeshDetector(option: FaceMeshDetectorOptions.faceMesh);

/// 영상 한 장에서 가장 큰 얼굴의 메시. Android만(ML Kit face mesh).
Future<FaceShape?> meshForInput(InputImage input, double w, double h) async {
  if (!Platform.isAndroid) return null;
  try {
    final ms = await _meshLive.processImage(input);
    if (ms.isEmpty) return null;
    final m = ms.reduce((a, b) => a.boundingBox.width > b.boundingBox.width ? a : b);
    return shapeOfMesh(m, w, h);
  } catch (e) {
    debugPrint('얼굴 메시 실패: $e');
    return null;
  }
}

/// 사진 파일 속 얼굴들의 메시.
Future<List<FaceShape>> meshesForFile(String path, double w, double h) async {
  if (!Platform.isAndroid) return const [];
  try {
    final ms = await _meshLive.processImage(InputImage.fromFilePath(path));
    return [for (final m in ms.take(4)) ?shapeOfMesh(m, w, h)];
  } catch (e) {
    debugPrint('사진 얼굴 메시 실패: $e');
    return const [];
  }
}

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
