import 'dart:io';

import 'package:dica/look.dart';
import 'package:flutter_test/flutter_test.dart';

/// 동영상 색표·날짜 그림이 ffmpeg에 넣을 모양으로 나오는지. DICA_VOUT=<폴더> 면 파일로도 남긴다.
void main() {
  test('필름 색표(.cube)와 날짜 그림', () {
    final f = cameras.first.films.first;
    final cube = filmCube(f);
    final lines = cube.trim().split('\n');
    expect(lines.first, 'LUT_3D_SIZE 33');
    expect(lines.length, 1 + 33 * 33 * 33);
    final png = stampPng(540, 1170, stampText(DateTime(2026, 12, 18)));
    expect(png.length, greaterThan(500));
    final out = Platform.environment['DICA_VOUT'];
    if (out != null) {
      for (final c in cameras) {
        for (final fl in c.films) {
          File('$out/${fl.id}.cube').writeAsStringSync(filmCube(fl));
        }
      }
      File('$out/stamp.png').writeAsBytesSync(png);
    }
  });
}
