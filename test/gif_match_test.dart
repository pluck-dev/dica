import 'dart:io';
import 'dart:typed_data';

import "package:dica/look.dart";
import 'package:dica/timelapse.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// 움짤 프레임(어둡고 차가운 미리보기)을 필름을 입힌 뒤 실제 현상본 색에 맞추는지.
void main() {
  test('움짤 색이 현상된 사진 색을 따라간다', () {
    final path = Platform.environment['DICA_SAMPLE'];
    img.Image base;
    if (path != null) {
      base = img.copyResize(img.decodeImage(File(path).readAsBytesSync())!, width: 900);
    } else {
      base = img.Image(width: 900, height: 1200);
      for (final p in base) {
        p.r = 60 + (p.x * 150 ~/ 900);
        p.g = 50 + (p.y * 150 ~/ 1200);
        p.b = 90;
      }
    }
    base = base.convert(format: img.Format.uint8, numChannels: 3);
    final film = filmById('lumix_deep'); // 사용자가 쓴 FX 33 · B
    final shot = develop(DevelopJob(img.encodeJpg(base), film.id, false, false, DateTime(2026, 12, 25), aspect: base.width / base.height));

    // 미리보기 흉내: 240폭, 25% 어둡고 파랗게
    final small = img.copyResize(base, width: 240);
    final rgb = Uint8List(small.width * small.height * 3);
    var i = 0;
    for (final p in small) {
      rgb[i++] = (p.r * 0.72).round();
      rgb[i++] = (p.g * 0.75).round();
      rgb[i++] = (p.b * 0.85).round().clamp(0, 255);
    }
    final frames = [
      for (var k = 0; k < 4; k++) TlFrame(rgb, small.width, small.height, shot: 1),
      TlFrame(rgb, small.width, small.height, shot: 1, flash: true),
    ];
    final looked = [for (final fr in frames) finishLook(img.Image.fromBytes(width: fr.w, height: fr.h, bytes: fr.rgb.buffer, numChannels: 3), film, light: true)];
    final lut = matchToShots(looked, frames, [shot])!;
    final fixed = applyLut(looked.first, lut);

    List<double> mean(img.Image im) {
      final m = [0.0, 0.0, 0.0];
      for (final p in im) {
        m[0] += p.r;
        m[1] += p.g;
        m[2] += p.b;
      }
      return [for (final v in m) v / (im.width * im.height)];
    }

    double diff(List<double> a, List<double> b) => [for (var c = 0; c < 3; c++) (a[c] - b[c]).abs()].reduce((x, y) => x + y);
    final target = mean(img.copyResize(img.decodeJpg(shot)!, width: 240));
    final before = diff(mean(looked.first), target), after = diff(mean(fixed), target);
    // ignore: avoid_print
    print('차이: 맞추기 전 ${before.toStringAsFixed(1)} → 후 ${after.toStringAsFixed(1)}');
    expect(after, lessThan(before * 0.3));
    expect(after, lessThan(8));

    // 실제 GIF도 만들어지는지
    final gif = makeTimelapseGif(GifJob(frames, film.id, shot, 1, shots: [shot]));
    expect(gif.length, greaterThan(1000));
  });
}
