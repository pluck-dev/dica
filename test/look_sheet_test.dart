import 'dart:io';

import 'package:dica/look.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// 같은 사진을 필름마다 현상해 비교 시트를 만든다(샘플 사진이 있을 때만).
void main() {
  test('필름 비교 시트', () {
    final path = Platform.environment['DICA_SAMPLE'] ?? 'C:/tmp/dica-samples/k18.png';
    if (!File(path).existsSync()) return;
    final src = img.encodeJpg(img.decodeImage(File(path).readAsBytesSync())!);
    final films = [for (final c in cameras) ...c.films];
    final tiles = <img.Image>[];
    for (final f in films) {
      final sw = Stopwatch()..start();
      final out = img.decodeJpg(develop(DevelopJob(src, f.id, false, false, DateTime(2026, 12, 18))))!;
      // ignore: avoid_print
      print('${f.id} ${out.width}x${out.height} ${sw.elapsedMilliseconds}ms');
      tiles.add(img.copyResize(out, width: 300));
    }
    final th = tiles.first.height;
    final sheet = img.Image(width: 300 * 4 + 50, height: (th + 10) * 3 + 10);
    img.fill(sheet, color: img.ColorRgb8(240, 240, 240));
    for (var i = 0; i < tiles.length; i++) {
      img.compositeImage(sheet, tiles[i], dstX: 10 + (i % 4) * 310, dstY: 10 + (i ~/ 4) * (th + 10));
    }
    File(Platform.environment['DICA_SHEET'] ?? 'C:/tmp/dica-samples/sheet.jpg').writeAsBytesSync(img.encodeJpg(sheet, quality: 90));
  });
}
