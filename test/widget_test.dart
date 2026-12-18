import 'dart:io';

import 'package:dica/frame.dart';
import 'package:dica/look.dart';
import 'package:dica/main.dart';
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
        // 하얀 띠(오른쪽 위 가운데)는 밝아야 한다 — 색 뒤집힘(얼룩) 방지
        final p = out.getPixel((out.width * 0.5).round(), (out.height * 0.15).round());
        expect(p.luminanceNormalized, greaterThan(0.6), reason: '${f.id} $p');
        var orange = 0;
        for (var y = (out.height * 0.9).round(); y < out.height; y++) {
          for (var x = (out.width * 0.55).round(); x < out.width; x++) {
            final q = out.getPixel(x, y);
            if (q.r > 200 && q.g > 90 && q.g < 190 && q.b < 120) orange++;
          }
        }
        if (!f.mono) expect(orange, greaterThan(150), reason: f.id);
      }
    }
  });

  testWidgets('화면 캡처: 카메라 고르기 → 필름 → 프레임', (t) async {
    await loadFonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(const DicaApp());
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/1_camera.png'));
    await t.tap(find.text('>  CW 07  <'));
    await t.pumpAndSettle();
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/2_film.png'));
    await t.tap(find.text('FILM B · 블루 아워'));
    await t.pump();
    await t.tap(find.text('>  NEXT  <'));
    await t.pumpAndSettle();
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/3_frame.png'));
    await t.drag(find.byType(ListView).last, const Offset(0, -600));
    await t.pumpAndSettle();
    await expectLater(find.byType(DicaApp), matchesGoldenFile('shots/4_options.png'));
  });

  testWidgets('프레임 합치기: 인생네컷 스트립', (t) async {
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
      // 셀카 좌우 뒤집기, 움짤
      final m = img.decodeJpg(develop(DevelopJob(sample(), 'sony_w', false, false, DateTime(2026, 12, 18), mirror: true)))!;
      expect(m.getPixel(m.width - 5, (m.height * 0.6).round()).b, greaterThan(m.getPixel(5, (m.height * 0.6).round()).b));
      final gif = img.decodeGif(makeGif([shot, shot, shot]))!;
      expect(gif.numFrames, 3);
    });
  });
}
