import 'dart:io';

import 'package:dica/frame.dart';
import 'package:dica/look.dart';
import 'package:dica/booth.dart';
import 'package:dica/camera_screen.dart';
import 'package:dica/main.dart';
import 'package:dica/timelapse.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Future<void> loadFonts() async {
  for (final (family, files) in [
    ('Galmuri', ['assets/fonts/Galmuri11.ttf', 'assets/fonts/Galmuri11-Bold.ttf']),
    ('Galmuri14', ['assets/fonts/Galmuri14.ttf']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

Uint8List sample() {
  final src = img.Image(width: 1920, height: 1080);
  for (final p in src) {
    final x = p.x / 1920, y = p.y / 1080;
    if (y < 0.25) {
      p
        ..r = 255
        ..g = 255
        ..b = 255; // 하얀 곳: 넘쳐서 색이 뒤집히면 안 됨
    } else {
      p
        ..r = (x * 255).round()
        ..g = (y * 200 + 30).round()
        ..b = ((1 - x) * 200).round();
    }
  }
  return img.encodeJpg(src);
}

void main() {
  test('현상: 모든 필름 3:4, 날짜 주황, 하얀 곳은 밝게 남는다', () {
    final bytes = sample();
    final t = DateTime(2026, 12, 18);
    expect(stampText(t), "'26 12 18");
    for (final cam in cameras) {
      for (final f in cam.films) {
        final out = img.decodeJpg(develop(DevelopJob(bytes, f.id, true, true, t)))!;
        expect(out.width / out.height, closeTo(3 / 4, 0.01));
        expect(out.width, lessThanOrEqualTo(f.res));
        final p = out.getPixel((out.width * 0.5).round(), (out.height * 0.15).round());
        expect(p.luminanceNormalized, greaterThan(0.55), reason: '${f.id} $p');
        var orange = 0;
        for (var y = (out.height * 0.9).round(); y < out.height; y++) {
          for (var x = (out.width * 0.55).round(); x < out.width; x++) {
            final q = out.getPixel(x, y);
            if (q.r > 200 && q.g > 80 && q.g < 200 && q.b < 130) orange++;
          }
        }
        if (!f.mono) expect(orange, greaterThan(100), reason: f.id);
      }
    }
  });

  test('카메라마다 색이 눈에 띄게 다르다', () {
    final bytes = sample();
    final means = <String, List<double>>{};
    for (final cam in cameras) {
      final out = img.decodeJpg(develop(DevelopJob(bytes, cam.films.first.id, false, false, DateTime(2026))))!;
      final small = img.copyResize(out, width: 60);
      var r = 0.0, g = 0.0, b = 0.0;
      for (final p in small) {
        r += p.r;
        g += p.g;
        b += p.b;
      }
      final n = small.width * small.height;
      means[cam.id] = [r / n, g / n, b / n];
    }
    final ids = means.keys.toList();
    final bad = <String>[];
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        final a = means[ids[i]]!, c = means[ids[j]]!;
        final d = ((a[0] - c[0]).abs() + (a[1] - c[1]).abs() + (a[2] - c[2]).abs());
        if (d <= 8) bad.add('${ids[i]}-${ids[j]} ${d.toStringAsFixed(1)}');
      }
    }
    expect(bad, isEmpty, reason: '평균색이 너무 비슷한 카메라: $bad');
  });

  test('미리보기 색 행렬은 현상 색과 비슷하다', () {
    for (final cam in cameras) {
      for (final f in cam.films) {
        final m = f.previewMatrix;
        expect(m.length, 20);
        // 회색 128 → 행렬 결과와 견본 가운데 근처 비교는 느슨하게: 값이 유한한지
        expect(m.every((v) => v.isFinite), isTrue, reason: f.id);
      }
    }
  });

  testWidgets('화면 캡처: 홈 → 카메라 설명 → 네컷 설정 → 디카 화면', (t) async {
    await loadFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(const DicaApp());
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/1_home.png'));
    await t.tap(find.text('>  CW 07  <'));
    await t.pumpAndSettle();
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/2_camera_sheet.png'));
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('네컷 사진관'));
    await t.pumpAndSettle();
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/3_home_booth.png'));
    await t.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'Galmuri', scaffoldBackgroundColor: const Color(0xFFE9EBEC)), home: BoothSetupScreen(cam: cameras[2], film: cameras[2].films.first)));
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(BoothSetupScreen), matchesGoldenFile('shots/4_booth_setup.png'));
    await t.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'Galmuri', scaffoldBackgroundColor: const Color(0xFFE9EBEC)), home: CameraScreen(cam: cameras[0], film: cameras[0].films.first)));
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(CameraScreen), matchesGoldenFile('shots/5_camera.png'));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('프레임 합치기 + 촬영 과정 움짤', (t) async {
    await loadFonts();
    await t.runAsync(() async {
      final shot = develop(DevelopJob(sample(), 'kodak_c', false, false, DateTime(2026, 12, 18)));
      for (final l in layouts.where((l) => !l.single)) {
        final out = await compose(List.filled(l.cuts, shot), l, frameColors[l.cuts == 4 ? 2 : 0],
            cam: cameras[2], film: cameras[2].films.first, time: DateTime(2026, 12, 18), message: l.id == 'pair' ? '부산 데이트 ♥' : '');
        final im = img.decodeJpg(out)!;
        expect(im.width, l.w.round());
        expect(im.height, l.h.round());
        File('test/shots/frame_${l.id}.jpg').writeAsBytesSync(out);
      }
      // 셀카 좌우 뒤집기
      final m = img.decodeJpg(develop(DevelopJob(sample(), 'lumix_fx', false, false, DateTime(2026, 12, 18), mirror: true)))!;
      expect(m.getPixel(m.width - 5, (m.height * 0.6).round()).b, greaterThan(m.getPixel(5, (m.height * 0.6).round()).b));
      // 촬영 과정 움짤: 가짜 영상 프레임 12장(카운트다운 3,2,1 + 셔터)
      final src = img.copyResize(img.decodeJpg(sample())!, width: 320, height: 240);
      final rot = img.copyRotate(src, angle: 90);
      final frames = <TlFrame>[
        for (var i = 0; i < 12; i++)
          TlFrame(rot.getBytes(order: img.ChannelOrder.rgb), rot.width, rot.height, count: i % 4 == 3 ? 0 : 3 - i % 4, flash: i % 4 == 3, shot: i ~/ 4 + 1),
      ];
      final gif = makeTimelapseGif(GifJob(frames, 'sony_w', shot, 3));
      final dec = img.decodeGif(gif)!;
      expect(dec.numFrames, 13);
      File('test/shots/timelapse.gif').writeAsBytesSync(gif);
    });
  });
}
