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

  test('얼굴 필터: AI 캐릭터 얼굴 4종을 메시로 입힘 + 손 쓸기 중 모습 (AI 모델 사진 2장)', () {
    final lms = jsonDecode(File('test/witch_demo_landmarks.json').readAsStringSync()) as Map<String, dynamic>;
    final rows = <img.Image>[];
    for (final name in const ['demo1.png', 'demo2.png']) {
      final src = img.decodePng(File('research/witch/$name').readAsBytesSync())!;
      final w = src.width.toDouble(), h = src.height.toDouble();
      final pts = [for (final p in lms[name] as List) Offset((p[0] as num) / w, (p[1] as num) / h)];
      final shape = FaceShape.fromMesh(pts);
      Offset at(int i) => Offset(pts[i].dx * w, pts[i].dy * h);
      final outs = <img.Image>[];
      for (final (k, _) in fxChars) {
        final out = applyWitch(src.clone(), WitchJob([shape], k, File('assets/fx/$k.webp').readAsBytesSync()));
        // 뺨(205)은 원본과 달라졌고, 얼굴 밖(왼쪽 위 모서리)은 그대로
        final a = out.getPixel(at(205).dx.round(), at(205).dy.round()), b = src.getPixel(at(205).dx.round(), at(205).dy.round());
        expect((a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs(), greaterThan(40), reason: '$name $k');
        expect(out.getPixel(3, 3), src.getPixel(3, 3));
        outs.add(out);
      }
      // 손 쓸기 중(오른쪽으로): 지나간 왼쪽은 마녀, 손 자리는 비우고, 오른쪽은 원본
      final sweep = src.clone();
      final ex = at(1).dx, gap = (at(454).dx - at(234).dx) * 0.2;
      for (var y = 0; y < src.height; y++) {
        for (var x = 0; x < (ex - gap).round(); x++) {
          sweep.setPixel(x, y, outs[0].getPixel(x, y));
        }
      }
      img.drawLine(sweep, x1: (ex - gap).round(), y1: at(10).dy.round(), x2: (ex - gap).round(), y2: at(152).dy.round(), color: img.ColorRgb8(184, 255, 138), thickness: 4);
      rows.addAll([src, sweep, ...outs].map((e) => img.copyResize(e, width: 300)));
    }
    final rh = rows.first.height;
    final sheet = img.Image(width: 1800, height: rh * 2);
    for (var i = 0; i < rows.length; i++) {
      img.compositeImage(sheet, rows[i], dstX: (i % 6) * 300, dstY: (i ~/ 6) * rh);
    }
    File('test/shots/witch.png').writeAsBytesSync(img.encodePng(sheet));
  });

  test('손 쓸기 판정: 손이 얼굴을 덮는 순간 한 번, 방향은 손이 온 쪽', () {
    List<Offset> ring(double cx, double cy, double r) => [for (var i = 0; i < 36; i++) Offset(cx + r * math.cos(i / 36 * 2 * math.pi), cy + r * 1.3 * math.sin(i / 36 * 2 * math.pi))];
    final face = FaceShape(ring(0.5, 0.45, 0.15), const [], const [], const [], 0.4, 0.65, 0.5);
    final sw = Swipe();
    var t = DateTime(2026);
    DateTime step() => t = t.add(const Duration(milliseconds: 100));
    var fired = 0;
    // 오른손이 왼쪽 밖에서 들어와 얼굴을 지나 오른쪽으로 나감
    for (final x in [0.1, 0.25, 0.42, 0.5, 0.58, 0.75, 0.9]) {
      if (sw.update([Offset(x, 0.45)], face, step())) {
        fired++;
        expect(sw.dir, 1);
      }
    }
    expect(fired, 1);
    expect(sw.covered, isFalse);
    // 손을 얼굴 옆에 세우기만 하면(얼굴 안쪽 영역 밖) 안 바뀜
    for (var i = 0; i < 5; i++) {
      expect(sw.update(const [Offset(0.33, 0.45), Offset(0.67, 0.45)], face, step()), isFalse);
    }
    // 반대 방향으로 쓸기
    var dir = 0;
    for (final x in [0.9, 0.7, 0.55, 0.45, 0.3, 0.1]) {
      if (sw.update([Offset(x, 0.45)], face, step())) dir = sw.dir;
    }
    expect(dir, -1);
  });
}
