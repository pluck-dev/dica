import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dica/facefx.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// ML Kit face mesh 점 번호가 MediaPipe(텍스처 UV를 만든 번호)와 같은지 실기기/에뮬레이터에서 확인.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('메시 점 번호 = MediaPipe 번호', (t) async {
    final lms = jsonDecode(await rootBundle.loadString('integration_test/assets/lm.json')) as Map<String, dynamic>;
    for (final name in ['demo1.png', 'demo2.png']) {
      final bytes = (await rootBundle.load('integration_test/assets/$name')).buffer.asUint8List();
      final f = File('${Directory.systemTemp.path}/$name')..writeAsBytesSync(bytes);
      final shapes = await meshesForFile(f.path, 768, 1024);
      expect(shapes, isNotEmpty, reason: name);
      final m = shapes.first.mesh!;
      final ref = lms[name] as List;
      var sum = 0.0;
      for (var i = 0; i < 468; i++) {
        sum += math.sqrt(math.pow(m[i].dx * 768 - (ref[i][0] as num), 2) + math.pow(m[i].dy * 1024 - (ref[i][1] as num), 2));
      }
      final avg = sum / 468;
      // ignore: avoid_print
      print('MESH $name 평균 차이 ${avg.toStringAsFixed(1)}px');
      expect(avg, lessThan(25));
    }
  });
}
