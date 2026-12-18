import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:dica/beauty.dart';
import 'package:dica/facefx.dart';
import 'package:flutter/painting.dart' show Offset;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

/// 타원 얼굴 윤곽을 가짜로 만들어 보정 방향·세기를 본다. 결과는 test/shots/beauty.png.
Face fakeFace(double cx, double cy, double rx, double ry) {
  final pts = [for (var i = 0; i < 36; i++) math.Point<int>((cx + rx * math.sin(i / 36 * 2 * math.pi)).round(), (cy - ry * math.cos(i / 36 * 2 * math.pi)).round())];
  final nose = [math.Point<int>((cx - rx * 0.22).round(), (cy + ry * 0.18).round()), math.Point<int>(cx.round(), (cy + ry * 0.22).round()), math.Point<int>((cx + rx * 0.22).round(), (cy + ry * 0.18).round())];
  final bridge = [math.Point<int>(cx.round(), (cy - ry * 0.2).round()), math.Point<int>(cx.round(), (cy + ry * 0.05).round())];
  return Face(
    boundingBox: Rect.fromLTRB(cx - rx, cy - ry, cx + rx, cy + ry),
    landmarks: {},
    contours: {
      FaceContourType.face: FaceContour(type: FaceContourType.face, points: pts),
      FaceContourType.noseBottom: FaceContour(type: FaceContourType.noseBottom, points: nose),
      FaceContourType.noseBridge: FaceContour(type: FaceContourType.noseBridge, points: bridge),
    },
  );
}

img.Image grid(int w, int h, Face f) {
  final im = img.Image(width: w, height: h);
  img.fill(im, color: img.ColorRgb8(245, 240, 230));
  for (var x = 0; x < w; x += 20) {
    img.drawLine(im, x1: x, y1: 0, x2: x, y2: h - 1, color: img.ColorRgb8(200, 200, 200));
  }
  for (var y = 0; y < h; y += 20) {
    img.drawLine(im, x1: 0, y1: y, x2: w - 1, y2: y, color: img.ColorRgb8(200, 200, 200));
  }
  final b = f.boundingBox;
  img.fillCircle(im, x: b.center.dx.round(), y: b.center.dy.round(), radius: 2, color: img.ColorRgb8(0, 0, 0));
  final pts = f.contours[FaceContourType.face]!.points;
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i], c = pts[(i + 1) % pts.length];
    img.drawLine(im, x1: a.x, y1: a.y, x2: c.x, y2: c.y, color: img.ColorRgb8(200, 60, 40), thickness: 3);
  }
  final n = f.contours[FaceContourType.noseBottom]!.points;
  img.drawLine(im, x1: n[0].x, y1: n[0].y - 30, x2: n[0].x, y2: n[0].y, color: img.ColorRgb8(40, 60, 200), thickness: 3);
  img.drawLine(im, x1: n[2].x, y1: n[2].y - 30, x2: n[2].x, y2: n[2].y, color: img.ColorRgb8(40, 60, 200), thickness: 3);
  return im;
}

void main() {
  test('브이라인·코 보정: 턱은 안쪽으로, 코는 좁게, 먼 곳은 그대로', () {
    const w = 600, h = 800;
    final f = fakeFace(300, 380, 170, 230);
    final src = grid(w, h, f);
    final rows = <img.Image>[src];
    for (final lv in const [BeautyLevel(1, 1), BeautyLevel(2, 2), BeautyLevel(3, 3)]) {
      final wp = warpForFace(f, w.toDouble(), h.toDouble(), lv)!;
      rows.add(applyWarps(src, [wp]));
    }
    // 턱선(입 높이) 왼쪽 빨간 선이 안쪽(오른쪽)으로 갔는지: 그 높이에서 가장 왼쪽 빨간 화소
    int leftRed(img.Image im, int y) {
      for (var x = 0; x < w ~/ 2; x++) {
        final p = im.getPixel(x, y);
        if (p.r > 170 && p.g < 110 && p.b < 90) return x;
      }
      return -1;
    }

    final y = 380 + (230 * 0.62).round();
    expect(leftRed(rows[3], y), greaterThan(leftRed(src, y) + 4));
    // 먼 곳(왼쪽 위 모서리)은 그대로
    expect(rows[3].getPixel(5, 5).r, src.getPixel(5, 5).r);
    final sheet = img.Image(width: w * 4, height: h);
    for (var i = 0; i < 4; i++) {
      img.compositeImage(sheet, rows[i], dstX: i * w);
    }
    File('test/shots/beauty.png').writeAsBytesSync(img.encodePng(img.copyResize(sheet, width: 1600)));
  });

  test('초록 마녀: 포털 안만 바뀌고, 고정이면 얼굴 전체', () {
    const w = 600, h = 800;
    List<Offset> ell(double cx, double cy, double rx, double ry, int n) => [for (var i = 0; i < n; i++) Offset((cx + rx * math.cos(i / n * 2 * math.pi)) / w, (cy + ry * math.sin(i / n * 2 * math.pi)) / h)];
    final shape = FaceShape(ell(300, 380, 170, 230, 36), ell(235, 330, 40, 16, 16), ell(365, 330, 40, 16, 16), ell(300, 500, 60, 18, 20), 330 / h, 610 / h, 0.5);
    img.Image skin() {
      final im = img.Image(width: w, height: h);
      img.fill(im, color: img.ColorRgb8(60, 60, 70));
      img.fillCircle(im, x: 300, y: 380, radius: 200, color: img.ColorRgb8(225, 180, 150));
      return im;
    }

    final half = applyWitch(skin(), WitchJob([shape], Rect.fromLTRB(0, 0.3, 1, 0.5)));
    final full = applyWitch(skin(), WitchJob([shape], null));
    // 포털 안(뺨 y=0.4)은 초록, 포털 밖(턱 y=0.7)은 원래 피부
    expect(half.getPixel(200, 320).g, greaterThan(half.getPixel(200, 320).r));
    expect(half.getPixel(300, 560).r, greaterThan(half.getPixel(300, 560).g));
    expect(full.getPixel(300, 560).g, greaterThan(full.getPixel(300, 560).r));
    final sheet = img.Image(width: w * 3, height: h);
    img.compositeImage(sheet, skin(), dstX: 0);
    img.compositeImage(sheet, half, dstX: w);
    img.compositeImage(sheet, full, dstX: w * 2);
    File('test/shots/witch.png').writeAsBytesSync(img.encodePng(img.copyResize(sheet, width: 1200)));
  });
}
