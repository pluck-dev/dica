import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

import 'facefx.dart';

/// 얼굴 보정: 브이라인(턱 안쪽으로 밀기 + 턱끝 살짝 내리기), 코(가로로 좁히기).
/// 좌표는 모두 정규화: 중심은 가로·세로 0~1, 길이(반지름·이동)는 가로 길이 비율.

class WarpPush {
  final double cx, cy, r, mx, my;
  const WarpPush(this.cx, this.cy, this.r, this.mx, this.my);
}

class Warp {
  final List<WarpPush> pushes;
  final double nx, ny, nrx, nry, nk;
  const Warp(this.pushes, {this.nx = 0, this.ny = 0, this.nrx = 0, this.nry = 0, this.nk = 0});

  bool get empty => pushes.isEmpty && nk <= 0;

  /// 다른 화면(미리보기 상자)으로 옮긴다. map: 정규화 점 → 정규화 점, scale: 가로 길이 비율 배율.
  Warp mapTo(ui.Offset Function(double x, double y) map, double scale) {
    final n = map(nx, ny);
    return Warp(
      [
        for (final p in pushes)
          () {
            final c = map(p.cx, p.cy);
            return WarpPush(c.dx, c.dy, p.r * scale, p.mx * scale, p.my * scale);
          }(),
      ],
      nx: n.dx,
      ny: n.dy,
      nrx: nrx * scale,
      nry: nry * scale,
      nk: nk,
    );
  }

  /// 새 값 쪽으로 부드럽게(미리보기 떨림 줄이기). 개수가 다르면 새 값.
  Warp lerpTo(Warp b, double t) {
    if (b.pushes.length != pushes.length) return b;
    double l(double x, double y) => x + (y - x) * t;
    return Warp(
      [
        for (var i = 0; i < pushes.length; i++)
          WarpPush(l(pushes[i].cx, b.pushes[i].cx), l(pushes[i].cy, b.pushes[i].cy), l(pushes[i].r, b.pushes[i].r), l(pushes[i].mx, b.pushes[i].mx), l(pushes[i].my, b.pushes[i].my)),
      ],
      nx: l(nx, b.nx),
      ny: l(ny, b.ny),
      nrx: l(nrx, b.nrx),
      nry: l(nry, b.nry),
      nk: b.nk,
    );
  }
}

/// 보정 세기(0~3단계).
class BeautyLevel {
  final int vline, nose;
  const BeautyLevel(this.vline, this.nose);
  bool get on => vline > 0 || nose > 0;
}

/// 얼굴 윤곽점(이미지 픽셀) → 보정. w,h = 이미지 크기.
Warp? warpForFace(Face f, double w, double h, BeautyLevel lv) {
  final face = f.contours[FaceContourType.face]?.points;
  if (face == null || face.length < 10) return null;
  final xs = face.map((p) => p.x.toDouble()), ys = face.map((p) => p.y.toDouble());
  final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
  final fw = maxX - minX;
  if (fw < 20) return null;
  final cx = (minX + maxX) / 2;
  final chin = face.reduce((a, b) => a.y > b.y ? a : b);
  final noseB = f.contours[FaceContourType.noseBottom]?.points;
  final noseBr = f.contours[FaceContourType.noseBridge]?.points;
  final top = ys.reduce(math.min);
  final noseY = noseB != null && noseB.isNotEmpty ? noseB.map((p) => p.y).reduce(math.max).toDouble() : top + (chin.y - top) * 0.62;
  final pushes = <WarpPush>[];
  if (lv.vline > 0) {
    final v = lv.vline / 3;
    final yMouth = noseY + (chin.y - noseY) * 0.35;
    final yLow = (yMouth + chin.y) / 2 + (chin.y - yMouth) * 0.1;
    math.Point<int> near(bool left, double y) => face.where((p) => left ? p.x < cx : p.x > cx).reduce((a, b) => (a.y - y).abs() < (b.y - y).abs() ? a : b);
    for (final left in [true, false]) {
      final p1 = near(left, yMouth), p2 = near(left, yLow);
      pushes.add(WarpPush(p1.x / w, p1.y / h, fw * 0.36 / w, (cx - p1.x) * 0.08 * v / w, 0));
      pushes.add(WarpPush(p2.x / w, p2.y / h, fw * 0.34 / w, (cx - p2.x) * 0.13 * v / w, -fw * 0.01 * v / w));
    }
    pushes.add(WarpPush(chin.x / w, (chin.y - fw * 0.05) / h, fw * 0.22 / w, 0, fw * 0.035 * v / w));
  }
  var nose = const Warp([]);
  if (lv.nose > 0 && noseB != null && noseB.length >= 3) {
    final nxs = noseB.map((p) => p.x.toDouble());
    final l = nxs.reduce(math.min), r = nxs.reduce(math.max);
    final ny0 = noseBr != null && noseBr.isNotEmpty ? noseBr.map((p) => p.y).reduce(math.min).toDouble() : noseY - fw * 0.3;
    final ncx = (l + r) / 2, ncy = (ny0 + noseY) / 2 + (noseY - ny0) * 0.15;
    nose = Warp(const [], nx: ncx / w, ny: ncy / h, nrx: (r - l) * 1.4 / w, nry: (noseY - ny0) * 0.85 / w, nk: 0.26 * lv.nose / 3);
  }
  return Warp(pushes, nx: nose.nx, ny: nose.ny, nrx: nose.nrx, nry: nose.nry, nk: nose.nk);
}

// ---------------- 사진에 입히기 (현상 isolate에서) ----------------

/// 역방향 매핑으로 얼굴만 다시 그린다(영향 범위 상자 안만).
img.Image applyWarps(img.Image src, List<Warp> warps) {
  if (warps.every((w) => w.empty)) return src;
  final w = src.width, h = src.height;
  final out = src.clone();
  for (final wp in warps) {
    // 영향 범위
    var x0 = w.toDouble(), y0 = h.toDouble(), x1 = 0.0, y1 = 0.0;
    void grow(double cx, double cy, double rx, double ry) {
      x0 = math.min(x0, cx - rx);
      x1 = math.max(x1, cx + rx);
      y0 = math.min(y0, cy - ry);
      y1 = math.max(y1, cy + ry);
    }

    for (final p in wp.pushes) {
      grow(p.cx * w, p.cy * h, p.r * w, p.r * w);
    }
    if (wp.nk > 0) grow(wp.nx * w, wp.ny * h, wp.nrx * w, wp.nry * w);
    final ix0 = x0.floor().clamp(0, w - 1), ix1 = x1.ceil().clamp(0, w - 1), iy0 = y0.floor().clamp(0, h - 1), iy1 = y1.ceil().clamp(0, h - 1);
    for (var y = iy0; y <= iy1; y++) {
      for (var x = ix0; x <= ix1; x++) {
        var qx = x + 0.5, qy = y + 0.5;
        for (final p in wp.pushes) {
          final r = p.r * w;
          if (r <= 0) continue;
          final dx = qx - p.cx * w, dy = qy - p.cy * h;
          final d2 = (dx * dx + dy * dy) / (r * r);
          if (d2 >= 1) continue;
          final k = (1 - d2) * (1 - d2);
          qx -= p.mx * w * k;
          qy -= p.my * w * k;
        }
        if (wp.nk > 0 && wp.nrx > 0) {
          final cx = wp.nx * w, cy = wp.ny * h;
          final ex = (qx - cx) / (wp.nrx * w), ey = (qy - cy) / (wp.nry * w);
          final e = ex * ex + ey * ey;
          if (e < 1) qx = cx + (qx - cx) * (1 + wp.nk * (1 - e) * (1 - e));
        }
        if ((qx - x - 0.5).abs() < 0.01 && (qy - y - 0.5).abs() < 0.01) continue;
        final px = src.getPixelInterpolate(qx - 0.5, qy - 0.5, interpolation: img.Interpolation.linear);
        out.setPixel(x, y, px);
      }
    }
  }
  return out;
}

// ---------------- 얼굴 찾기 ----------------

final _still = FaceDetector(options: FaceDetectorOptions(enableContours: true, performanceMode: FaceDetectorMode.accurate, minFaceSize: 0.08));
final _live = FaceDetector(options: FaceDetectorOptions(enableContours: true, performanceMode: FaceDetectorMode.fast, minFaceSize: 0.15));

/// 찍은 사진(JPEG 바이트)에서 얼굴마다 보정을 만든다. 좌표는 방향을 바로 세운 사진 기준(뒤집기 전).
Future<List<Warp>> warpsForPhoto(Uint8List jpeg, BeautyLevel lv) async => (await photoFaces(jpeg, lv, shapes: false)).$1;

/// 사진 속 얼굴 → (보정, 얼굴 모양). 둘 다 바로 세운 사진 정규화.
Future<(List<Warp>, List<FaceShape>)> photoFaces(Uint8List jpeg, BeautyLevel lv, {bool shapes = true}) async {
  if (!(lv.on || shapes) || !(Platform.isAndroid || Platform.isIOS)) return (const <Warp>[], const <FaceShape>[]);
  try {
    final dir = Directory.systemTemp;
    final f = File('${dir.path}/beauty_${DateTime.now().microsecondsSinceEpoch}.jpg')..writeAsBytesSync(jpeg);
    final faces = await _still.processImage(InputImage.fromFilePath(f.path));
    // 방향을 바로 세운 크기
    final dec = img.decodeJpg(jpeg);
    if (dec == null) return (const <Warp>[], const <FaceShape>[]);
    final o = img.bakeOrientation(dec);
    final w = o.width.toDouble(), h = o.height.toDouble();
    // 마녀는 얼굴 메시(468점)로, 안 되면 윤곽으로
    var meshes = shapes ? await meshesForFile(f.path, w, h) : const <FaceShape>[];
    try {
      f.deleteSync();
    } catch (_) {}
    if (shapes && meshes.isEmpty) meshes = [for (final face in faces.take(4)) ?shapeOf(face, w, h)];
    return (lv.on ? [for (final face in faces.take(4)) ?warpForFace(face, w, h, lv)] : const <Warp>[], meshes);
  } catch (e) {
    debugPrint('얼굴 찾기 실패: $e');
    return (const <Warp>[], const <FaceShape>[]);
  }
}

/// 카메라 영상 한 장 분석 결과(바로 세운 영상 정규화).
class FrameResult {
  final Warp? warp;
  final FaceShape? shape;
  final List<Offset> hands;
  const FrameResult(this.warp, this.shape, this.hands);
}

/// 카메라 영상 → InputImage + 바로 세운 크기.
(InputImage, double, double)? frameInput(CameraImage im, CameraDescription cam) {
  final rot = InputImageRotationValue.fromRawValue(cam.sensorOrientation) ?? InputImageRotation.rotation0deg;
  if (Platform.isAndroid && im.planes.length != 1) return null; // nv21만
  final input = InputImage.fromBytes(
    bytes: im.planes[0].bytes,
    metadata: InputImageMetadata(
      size: ui.Size(im.width.toDouble(), im.height.toDouble()),
      rotation: rot,
      format: Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888,
      bytesPerRow: im.planes[0].bytesPerRow,
    ),
  );
  final turned = Platform.isAndroid && (rot == InputImageRotation.rotation90deg || rot == InputImageRotation.rotation270deg);
  return (input, (turned ? im.height : im.width).toDouble(), (turned ? im.width : im.height).toDouble());
}

/// 얼굴(보정·모양)과, 얼굴 필터면 메시·손 위치까지.
Future<FrameResult?> analyzeFrame(CameraImage im, CameraDescription cam, BeautyLevel lv, {bool fx = false}) async {
  try {
    final fi = frameInput(im, cam);
    if (fi == null) return null;
    final (input, w, h) = fi;
    // 얼굴 필터면 메시(캐릭터 텍스처용)와 손 위치, 보정이 켜져 있으면 윤곽(보정용)
    final mesh = fx ? await meshForInput(input, w, h) : null;
    final faces = lv.on || (fx && mesh == null) ? await _live.processImage(input) : const <Face>[];
    final hands = fx ? await handsForInput(input, w, h) : const <Offset>[];
    final f = faces.isEmpty ? null : faces.reduce((a, b) => a.boundingBox.width > b.boundingBox.width ? a : b);
    final shape = mesh ?? (f == null ? null : shapeOf(f, w, h));
    if (shape == null && hands.isEmpty) return null;
    return FrameResult(lv.on && f != null ? warpForFace(f, w, h, lv) : null, shape, hands);
  } catch (e) {
    debugPrint('영상 분석 실패: $e');
    return null;
  }
}

/// 카메라 영상 한 장 → 가장 큰 얼굴의 보정(바로 세운 영상 기준 정규화) + 그 크기.
Future<(Warp, ui.Size)?> warpForFrame(CameraImage im, CameraDescription cam, BeautyLevel lv) async {
  try {
    final rot = InputImageRotationValue.fromRawValue(cam.sensorOrientation) ?? InputImageRotation.rotation0deg;
    final InputImage input;
    if (Platform.isAndroid) {
      if (im.planes.length != 1) return null; // nv21만
      input = InputImage.fromBytes(
        bytes: im.planes[0].bytes,
        metadata: InputImageMetadata(size: ui.Size(im.width.toDouble(), im.height.toDouble()), rotation: rot, format: InputImageFormat.nv21, bytesPerRow: im.planes[0].bytesPerRow),
      );
    } else {
      input = InputImage.fromBytes(
        bytes: im.planes[0].bytes,
        metadata: InputImageMetadata(size: ui.Size(im.width.toDouble(), im.height.toDouble()), rotation: rot, format: InputImageFormat.bgra8888, bytesPerRow: im.planes[0].bytesPerRow),
      );
    }
    final faces = await _live.processImage(input);
    if (faces.isEmpty) return null;
    final f = faces.reduce((a, b) => a.boundingBox.width > b.boundingBox.width ? a : b);
    final turned = Platform.isAndroid && (rot == InputImageRotation.rotation90deg || rot == InputImageRotation.rotation270deg);
    final w = (turned ? im.height : im.width).toDouble(), h = (turned ? im.width : im.height).toDouble();
    final wp = warpForFace(f, w, h, lv);
    return wp == null ? null : (wp, ui.Size(w, h));
  } catch (e) {
    debugPrint('실시간 얼굴 찾기 실패: $e');
    return null;
  }
}

// ---------------- 미리보기 셰이더 ----------------

ui.FragmentProgram? _program;
bool _loading = false;

Future<void> loadBeautyShader() async {
  if (_program != null || _loading || !ui.ImageFilter.isShaderFilterSupported) return;
  _loading = true;
  try {
    _program = await ui.FragmentProgram.fromAsset('shaders/beauty.frag');
  } catch (e) {
    debugPrint('보정 셰이더를 못 읽었어요: $e');
  } finally {
    _loading = false;
  }
}

/// 미리보기 상자 기준 Warp → 이미지 필터(지원 안 하면 null).
ui.ImageFilter? beautyFilter(Warp wp) {
  final prog = _program;
  if (prog == null || wp.empty) return null;
  final s = prog.fragmentShader();
  // 0,1: uSize(엔진이 채움)
  var i = 2;
  for (var k = 0; k < 6; k++) {
    final p = k < wp.pushes.length ? wp.pushes[k] : null;
    for (final v in [p?.cx ?? 0, p?.cy ?? 0, p?.r ?? 0, 0.0, p?.mx ?? 0, p?.my ?? 0, 0.0, 0.0]) {
      s.setFloat(i++, v);
    }
  }
  for (final v in [wp.nx, wp.ny, wp.nrx, wp.nry, wp.nk]) {
    s.setFloat(i++, v);
  }
  return ui.ImageFilter.shader(s);
}

/// 앱 시작 때 셰이더를 미리 읽어 둔다.
void warmBeauty() {
  ServicesBinding.instance;
  loadBeautyShader();
}
