import 'dart:io';

import 'package:dica/look.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('현상: 가로 1920x1080 → 세로 3:4, 날짜 자리가 주황', () {
    final src = img.Image(width: 1920, height: 1080);
    img.fill(src, color: img.ColorRgb8(60, 90, 120));
    final bytes = img.encodeJpg(src);
    final t = DateTime(2026, 12, 18);
    expect(stampText(t), "'26 12 18");
    for (final look in Look.values) {
      for (final flash in [true, false]) {
        final sw = Stopwatch()..start();
        final out = img.decodeJpg(develop(DevelopJob(bytes, look, true, flash, false, t)))!;
        // ignore: avoid_print
        print('$look flash=$flash ${out.width}x${out.height} ${sw.elapsedMilliseconds}ms');
        expect(out.width / out.height, closeTo(3 / 4, 0.01));
        var orange = 0;
        for (var y = (out.height * 0.9).round(); y < out.height; y++) {
          for (var x = (out.width * 0.6).round(); x < out.width; x++) {
            final p = out.getPixel(x, y);
            if (p.r > 200 && p.g > 90 && p.g < 190 && p.b < 120) orange++;
          }
        }
        expect(orange, greaterThan(200), reason: '$look');
        if (look == Look.ccd && flash) File('build/sample.jpg').writeAsBytesSync(img.encodeJpg(out));
      }
    }
  });
}
