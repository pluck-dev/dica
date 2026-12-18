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

/// 얼굴 필터: 손으로 얼굴 앞을 휙 쓸면 AI로 만든 캐릭터 얼굴(마녀·광대·해골·사이보그)로 바뀐다.
/// 릴스에서 영상 편집으로 하던 "손 지나갈 때 컷 전환"을 촬영 화면에서 바로 보여 준다:
/// 손이 지나간 쪽부터 새 얼굴이 드러나고(손 자리는 비워 손이 보이게), 손이 빠지면 완전히 바뀐다.
/// 좌표는 모두 정규화(가로·세로 0~1).

/// (텍스처 이름, 보이는 이름). 텍스처는 assets/fx/<이름>.webp, 만드는 법은 research/witch/gen.py.
const fxChars = [('witch', '초록 마녀'), ('clown', '광대'), ('skull', '해골'), ('cyborg', '사이보그')];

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

/// 보이는 손마다 가운데(손목·검지·새끼·엄지 평균). w,h = 바로 세운 영상 크기.
List<Offset> handsOf(Pose pose, double w, double h) {
  final out = <Offset>[];
  for (final ts in const [
    [PoseLandmarkType.leftWrist, PoseLandmarkType.leftIndex, PoseLandmarkType.leftPinky, PoseLandmarkType.leftThumb],
    [PoseLandmarkType.rightWrist, PoseLandmarkType.rightIndex, PoseLandmarkType.rightPinky, PoseLandmarkType.rightThumb],
  ]) {
    final pts = [for (final t in ts) ?pose.landmarks[t]].where((l) => l.likelihood > 0.45).toList();
    if (pts.length < 2) continue;
    // 손바닥 쪽(검지·새끼)에 더 무게
    out.add(Offset(pts.map((l) => l.x).reduce((a, b) => a + b) / pts.length / w, pts.map((l) => l.y).reduce((a, b) => a + b) / pts.length / h));
  }
  return out;
}

/// 손 쓸기 판정. 손이 얼굴 앞을 덮는 순간 한 번 전환(손이 얼굴을 가린 사이에 컷 — 릴스 편집 방식).
/// 덮고 있는 동안 [edge](손 가로 위치)와 [dir](손이 움직이는 방향)으로 반쯤 바뀐 모습을 그린다.
class Swipe {
  Rect? face;
  DateTime _faceAt = DateTime(0), _clearAt = DateTime(0), _coverAt = DateTime(0);
  bool covered = false;
  double? edge;
  int dir = 1;
  double? _lastX;

  /// 손 폭 절반(정규화) — 이 폭만큼은 손이 보이게 비운다.
  double get gap => (face?.width ?? 0.3) * 0.2;

  /// true면 이번에 다음 캐릭터로.
  bool update(List<Offset> hands, FaceShape? s, DateTime now) {
    if (s != null) {
      final xs = s.face.map((p) => p.dx), ys = s.face.map((p) => p.dy);
      face = Rect.fromLTRB(xs.reduce(math.min), ys.reduce(math.min), xs.reduce(math.max), ys.reduce(math.max));
      _faceAt = now;
    }
    final f = face;
    if (f == null || now.difference(_faceAt).inMilliseconds > 1500) {
      covered = false;
      edge = null;
      _lastX = null;
      return false;
    }
    final zone = Rect.fromLTRB(f.left + f.width * 0.12, f.top, f.right - f.width * 0.12, f.bottom);
    Offset? h;
    for (final c in hands) {
      if (zone.contains(c) && (h == null || (c - f.center).distance < (h - f.center).distance)) h = c;
    }
    if (h == null) {
      if (covered) {
        covered = false;
        edge = null;
        _clearAt = now;
      }
      double? near;
      for (final c in hands) {
        if (near == null || (c.dx - f.center.dx).abs() < (near - f.center.dx).abs()) near = c.dx;
      }
      _lastX = near;
      return false;
    }
    final fire = !covered && now.difference(_clearAt).inMilliseconds > 350;
    if (fire) {
      final from = _lastX;
      dir = from == null || (h.dx - from).abs() < 0.01 ? (h.dx < f.center.dx ? 1 : -1) : (h.dx > from ? 1 : -1);
      covered = true;
      _coverAt = now;
    }
    // 손을 얼굴에 오래 대고 있으면 반쪽 모습은 끝내고 새 얼굴로
    edge = now.difference(_coverAt).inMilliseconds > 1200 ? null : h.dx;
    _lastX = h.dx;
    return fire;
  }
}

const witchSkin = Color(0xFF3FAE5A);

// ---------------- 캐릭터 텍스처 (AI로 만든 얼굴, assets/fx/<이름>.webp) ----------------

final fxTex = <String, ui.Image>{};
final fxBytes = <String, Uint8List>{};

Future<void> loadFx() async {
  for (final (k, _) in fxChars) {
    if (fxTex.containsKey(k)) continue;
    final data = await rootBundle.load('assets/fx/$k.webp');
    fxBytes[k] = data.buffer.asUint8List();
    final codec = await ui.instantiateImageCodec(fxBytes[k]!);
    fxTex[k] = (await codec.getNextFrame()).image;
  }
}

Uint16List? _tris;
Uint16List get _meshTris => _tris ??= Uint16List.fromList(meshTris);

/// 미리보기 위 캐릭터 얼굴. 좌표는 상자 픽셀.
/// [edge]가 있으면 손 쓸기 중: 손이 지나간 쪽([dir] 반대편)은 [now], 아직 안 지나간 쪽은 [before], 손 자리([gap])는 비운다.
class FxPainter extends CustomPainter {
  final FaceShape? shape; // 상자 정규화
  final String? now, before; // 캐릭터 이름(null = 원본)
  final double? edge; // 상자 정규화 x
  final int dir; // 상자 기준 +1 = 오른쪽으로
  final double gap;
  FxPainter(this.shape, this.now, this.before, this.edge, this.dir, this.gap);

  void _face(Canvas c, Size s, FaceShape sh, String key) {
    final t = fxTex[key], uv = fxUV[key];
    if (sh.mesh == null || t == null || uv == null) {
      c.drawPath(
        Path()..addPolygon([for (final p in sh.face) Offset(p.dx * s.width, p.dy * s.height)], true),
        Paint()
          ..color = witchSkin.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      return;
    }
    final tw = t.width.toDouble(), th = t.height.toDouble();
    final v = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.fromList([
        for (final p in sh.mesh!) ...[p.dx * s.width, p.dy * s.height],
      ]),
      textureCoordinates: Float32List.fromList([
        for (var i = 0; i < uv.length; i += 2) ...[uv[i] * tw, uv[i + 1] * th],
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
  }

  @override
  void paint(Canvas c, Size s) {
    final sh = shape;
    if (sh == null) return;
    final e = edge;
    if (e == null) {
      if (now != null) _face(c, s, sh, now!);
      return;
    }
    final x = e * s.width, g = gap * s.width;
    // 손이 지나간 쪽 = 새 얼굴
    final passed = dir > 0 ? Rect.fromLTRB(0, 0, x - g, s.height) : Rect.fromLTRB(x + g, 0, s.width, s.height);
    final ahead = dir > 0 ? Rect.fromLTRB(x + g, 0, s.width, s.height) : Rect.fromLTRB(0, 0, x - g, s.height);
    for (final (r, k) in [(passed, now), (ahead, before)]) {
      if (k == null || r.width <= 0) continue;
      c.save();
      c.clipRect(r);
      _face(c, s, sh, k);
      c.restore();
    }
    // 바뀌는 경계에 은은한 빛
    final bx = dir > 0 ? x - g : x + g;
    final fy = sh.face.map((p) => p.dy * s.height);
    final top = fy.reduce(math.min), bottom = fy.reduce(math.max);
    c.drawLine(
      Offset(bx, top),
      Offset(bx, bottom),
      Paint()
        ..color = const Color(0xCCB8FF8A)
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
  }

  @override
  bool shouldRepaint(FxPainter o) => true;
}

// ---------------- 사진에 입히기 (현상 isolate) ----------------

/// 사진 위 캐릭터 얼굴. 좌표는 바로 세운 사진 정규화. [key] = 캐릭터 이름, [tex] = 그 webp 바이트.
class WitchJob {
  final List<FaceShape> faces;
  final String key;
  final Uint8List? tex;
  const WitchJob(this.faces, this.key, this.tex);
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
  final tex = j.tex == null ? null : img.decodeImage(j.tex!);
  for (final s in j.faces) {
    final uv = fxUV[j.key];
    if (s.mesh != null && tex != null && uv != null) {
      _paintMesh(im, s.mesh!, tex, uv);
      continue;
    }
    // 메시 없음: 피부만 초록 톤
    final face = [for (final p in s.face) Offset(p.dx * w, p.dy * h)];
    final xs = face.map((p) => p.dx), ys = face.map((p) => p.dy);
    final x0 = xs.reduce(math.min).floor().clamp(0, w - 1), x1 = xs.reduce(math.max).ceil().clamp(0, w - 1);
    final y0 = ys.reduce(math.min).floor().clamp(0, h - 1), y1 = ys.reduce(math.max).ceil().clamp(0, h - 1);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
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
void _paintMesh(img.Image im, List<Offset> mesh, img.Image tex, List<double> witchUV) {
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

Future<List<Offset>> handsForInput(InputImage input, double w, double h) async {
  try {
    final poses = await _pose.processImage(input);
    return [for (final p in poses) ...handsOf(p, w, h)];
  } catch (e) {
    debugPrint('포즈 찾기 실패: $e');
  }
  return const [];
}

/// 정규화 Rect를 다른 좌표로.
Rect mapRect(Rect r, Offset Function(double x, double y) m) {
  final a = m(r.left, r.top), b = m(r.right, r.bottom);
  return Rect.fromPoints(a, b);
}

ui.Offset lerpO(ui.Offset a, ui.Offset b, double t) => a + (b - a) * t;
