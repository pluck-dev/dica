import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// 색감. previewMatrix는 찍기 전 화면용 근사치, 실제 사진은 develop()에서 만든다.
enum Look {
  ccd('디카'),
  film('필름'),
  mono('흑백');

  final String label;
  const Look(this.label);

  List<double> get previewMatrix => switch (this) {
        Look.ccd => _sat(1.18, contrast: 1.1, offset: [-2, 0, 8]),
        Look.film => _sat(0.88, contrast: 0.92, offset: [18, 8, -8]),
        Look.mono => _sat(0, contrast: 1.2, offset: [0, 0, 0]),
      };
}

List<double> _sat(double s, {double contrast = 1, required List<double> offset}) {
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
  final t = 128 * (1 - contrast);
  List<double> row(double a, double b, double c, double o) => [a * contrast, b * contrast, c * contrast, 0, t + o];
  return [
    ...row(sr + s, sg, sb, offset[0]),
    ...row(sr, sg + s, sb, offset[1]),
    ...row(sr, sg, sb + s, offset[2]),
    0, 0, 0, 1, 0,
  ];
}

/// 옛 디카 날짜: '26 12 18
String stampText(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return "'${two(t.year % 100)} ${two(t.month)} ${two(t.day)}";
}

class DevelopJob {
  final Uint8List bytes;
  final Look look;
  final bool stamp;
  final bool flash;
  final bool front;
  final DateTime time;
  const DevelopJob(this.bytes, this.look, this.stamp, this.flash, this.front, this.time);
}

/// 사진 현상: 방향 바로잡기 → 3:4로 자르기 → 색감 → 플래시 느낌 → 날짜 → JPEG.
Uint8List develop(DevelopJob j) {
  var im = img.decodeImage(j.bytes)!;
  im = img.bakeOrientation(im);
  // 3:4 세로로 가운데 자르기
  final targetW = (im.height * 3 / 4).round();
  if (im.width > targetW) {
    im = img.copyCrop(im, x: (im.width - targetW) ~/ 2, y: 0, width: targetW, height: im.height);
  } else {
    final targetH = (im.width * 4 / 3).round();
    if (im.height > targetH) im = img.copyCrop(im, x: 0, y: (im.height - targetH) ~/ 2, width: im.width, height: targetH);
  }
  if (im.width > 1200) im = img.copyResize(im, width: 1200, interpolation: img.Interpolation.average);

  switch (j.look) {
    case Look.ccd:
      im = img.adjustColor(im, contrast: 1.12, saturation: 1.2, gamma: 0.96, brightness: j.flash ? 1.08 : 1.0);
      im = img.colorOffset(im, red: -2, blue: 8);
    case Look.film:
      im = img.adjustColor(im, contrast: 0.92, saturation: 0.88, brightness: j.flash ? 1.06 : 1.0);
      im = img.colorOffset(im, red: 18, green: 8, blue: -8);
      _liftBlacks(im, 22);
    case Look.mono:
      im = img.grayscale(im);
      im = img.adjustColor(im, contrast: 1.25, brightness: j.flash ? 1.06 : 1.0);
  }
  // 플래시: 가운데는 밝고 가장자리는 떨어지는 옛 디카 플래시
  im = img.vignette(im, start: j.flash ? 0.35 : 0.55, end: 1.25, amount: j.flash ? 0.55 : 0.3);
  im = img.noise(im, j.look == Look.ccd ? 5 : 7);

  if (j.stamp) _drawStamp(im, stampText(j.time));
  return img.encodeJpg(im, quality: 90);
}

void _liftBlacks(img.Image im, int floor) {
  for (final p in im) {
    p
      ..r = floor + p.r * (255 - floor) / 255
      ..g = floor + p.g * (255 - floor) / 255
      ..b = floor + p.b * (255 - floor) / 255;
  }
}

/// 주황 날짜를 작게 그린 뒤 키워서 붙인다(옛 디카처럼 두툼하고 살짝 번지게).
void _drawStamp(img.Image im, String text) {
  final font = img.arial24;
  final w = text.length * 15 + 16;
  const h = 34;
  final small = img.Image(width: w, height: h, numChannels: 4);
  img.drawString(small, text, font: font, x: 6, y: 4, color: img.ColorRgba8(255, 138, 42, 255));
  final scale = im.width / 900; // 1200px 사진에서 약 1.33배
  var big = img.copyResize(small, width: (w * scale).round(), height: (h * scale).round(), interpolation: img.Interpolation.linear);
  final glow = img.gaussianBlur(big.clone(), radius: (3 * scale).round());
  final x = im.width - big.width - (im.width * 0.04).round();
  final y = im.height - big.height - (im.height * 0.035).round();
  img.compositeImage(im, glow, dstX: x, dstY: y, blend: img.BlendMode.screen);
  img.compositeImage(im, big, dstX: x, dstY: y);
}
