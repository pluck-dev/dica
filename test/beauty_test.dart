import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:dica/beauty.dart';
import 'package:dica/facefx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

/// 타원 얼굴 윤곽을 가짜로 만들어 보정 방향·세기를 본다. 결과는 test/shots/beauty.png.
Face fakeFace(double cx, double cy, double rx, double ry) {
  final pts = [for (var i = 0; i < 36; i++) math.Point<int>((cx + rx * math.sin(i / 36 * 2 * math.pi)).round(), (cy - ry * math.cos(i / 36 * 2 * math.pi)).round())];
  final nose = [
    math.Point<int>((cx - rx * 0.22).round(), (cy + ry * 0.18).round()),
    math.Point<int>(cx.round(), (cy + ry * 0.22).round()),
    math.Point<int>((cx + rx * 0.22).round(), (cy + ry * 0.18).round()),
  ];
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

  test('초록 마녀: AI 마녀 얼굴을 메시로 입힘 — 포털 안만, 고정이면 얼굴 전체 (AI 모델 사진 2장)', () {
    final tex = File('assets/fx/witch.webp').readAsBytesSync();
    final lms = jsonDecode(File('test/witch_demo_landmarks.json').readAsStringSync()) as Map<String, dynamic>;
    final rows = <img.Image>[];
    for (final (name, portal) in const [('demo1.png', Rect.fromLTRB(0.1, 0.3, 0.9, 0.5)), ('demo2.png', Rect.fromLTRB(0.1, 0.27, 0.9, 0.45))]) {
      final src = img.decodePng(File('research/witch/$name').readAsBytesSync())!;
      final w = src.width.toDouble(), h = src.height.toDouble();
      final pts = [for (final p in lms[name] as List) Offset((p[0] as num) / w, (p[1] as num) / h)];
      final shape = FaceShape.fromMesh(pts);
      final half = applyWitch(src.clone(), WitchJob([shape], portal, tex));
      final full = applyWitch(src.clone(), WitchJob([shape], null, tex));
      // 고정이면 뺨(메시 205번)이 초록, 포털 아래 턱(152번 위쪽)은 포털일 때 원래 피부
      Offset at(int i) => Offset(pts[i].dx * w, pts[i].dy * h);
      final cheek = full.getPixel(at(205).dx.round(), at(205).dy.round());
      expect(cheek.g, greaterThan(cheek.r));
      final chin = at(152) + const Offset(0, -12);
      final hc = half.getPixel(chin.dx.round(), chin.dy.round());
      expect(hc.r, greaterThan(hc.g));
      // 포털 테두리
      final pr = Rect.fromLTRB(portal.left * w, portal.top * h, portal.right * w, portal.bottom * h);
      img.drawRect(half, x1: pr.left.round(), y1: pr.top.round(), x2: pr.right.round(), y2: pr.bottom.round(), color: img.ColorRgb8(156, 255, 107), thickness: 4, radius: 18);
      rows.add(img.copyResize(src, width: 400));
      rows.add(img.copyResize(half, width: 400));
      rows.add(img.copyResize(full, width: 400));
    }
    final rh = rows.first.height;
    final sheet = img.Image(width: 1200, height: rh * 2);
    for (var i = 0; i < rows.length; i++) {
      img.compositeImage(sheet, rows[i], dstX: (i % 3) * 400, dstY: (i ~/ 3) * rh);
    }
    File('test/shots/witch.png').writeAsBytesSync(img.encodePng(sheet));
  });
}
