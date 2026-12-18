import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:image/image.dart' as img;

/// 디카 기종 하나의 "느낌" 설정.
/// 기종별 공식 색 설정값은 공개된 게 없어서, 리뷰·기사에 나온 경향(아래 note)을 값으로 옮겼다.
class Dica {
  final String id;
  final String name;
  final String year;
  final String note; // 화면에 보이는 한 줄 설명
  final Color body; // 카드 그림 몸통 색
  final double exposure; // 1 = 그대로. 크면 하이라이트가 잘 날아감
  final double contrast;
  final double saturation;
  final double gamma; // <1 밝게
  final List<double> shadowTint; // 어두운 곳에 더할 RGB
  final List<double> highlightTint; // 밝은 곳에 더할 RGB
  final double satDarken; // 진한 색을 어둡게 누르는 정도 (올림푸스)
  final double soft; // 흐림 반경 (옛 렌즈·낮은 화소)
  final int width; // 저장 가로 화소 (세로는 4:3)
  final double noise;
  const Dica({
    required this.id,
    required this.name,
    required this.year,
    required this.note,
    required this.body,
    this.exposure = 1,
    this.contrast = 1,
    this.saturation = 1,
    this.gamma = 1,
    this.shadowTint = const [0, 0, 0],
    this.highlightTint = const [0, 0, 0],
    this.satDarken = 0,
    this.soft = 0,
    this.width = 1080,
    this.noise = 5,
  });

  /// 찍기 전 화면에 씌우는 근사 색 (실제 사진은 develop에서 만든다).
  List<double> get previewMatrix {
    final s = saturation;
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
    final c = contrast * exposure;
    final t = 128 * (1 - contrast);
    List<double> row(double a, double b, double d, int i) =>
        [a * c, b * c, d * c, 0, t + (shadowTint[i] + highlightTint[i]) / 2];
    return [...row(sr + s, sg, sb, 0), ...row(sr, sg + s, sb, 1), ...row(sr, sg, sb + s, 2), 0, 0, 0, 1, 0];
  }
}

const dicas = <Dica>[
  Dica(
    id: 'sony_w',
    name: '소니 사이버샷 W',
    year: '2007 · CCD',
    note: 'CCD 감성 대표. 피부가 주황빛으로 따뜻하고 어두운 곳에 초록 기운',
    body: Color(0xFFC9CCD1),
    exposure: 1.06,
    contrast: 1.12,
    saturation: 1.15,
    shadowTint: [-4, 8, 0],
    highlightTint: [14, 6, -10],
    soft: 0.6,
    width: 1080,
    noise: 6,
  ),
  Dica(
    id: 'canon_ixus',
    name: '캐논 익서스',
    year: '2005 · CCD',
    note: '자연스럽고 예쁜 피부색. 그림자에 살짝 자줏빛',
    body: Color(0xFFE4E1DA),
    exposure: 1.03,
    contrast: 1.06,
    saturation: 1.08,
    gamma: 0.96,
    shadowTint: [8, -2, 8],
    highlightTint: [6, 3, 0],
    soft: 0.4,
    width: 1080,
    noise: 4,
  ),
  Dica(
    id: 'kodak_c',
    name: '코닥 이지쉐어 C',
    year: '2007 · CCD',
    note: '따뜻한 톤, 밝은 곳이 살짝 날아가고 부드러운 그러데이션',
    body: Color(0xFF3A3A3D),
    exposure: 1.14,
    contrast: 0.94,
    saturation: 1.05,
    gamma: 0.94,
    shadowTint: [10, 4, -6],
    highlightTint: [16, 8, -14],
    soft: 1.0,
    width: 960,
    noise: 7,
  ),
  Dica(
    id: 'lumix_fx',
    name: '루믹스 FX',
    year: '2007 · CCD · 라이카 렌즈',
    note: '라이카 렌즈로 또렷하고 산뜻한 색',
    body: Color(0xFFB8BCC2),
    exposure: 1.0,
    contrast: 1.16,
    saturation: 1.2,
    shadowTint: [0, 0, 6],
    highlightTint: [2, 2, 0],
    soft: 0,
    width: 1080,
    noise: 4,
  ),
  Dica(
    id: 'fuji_finepix',
    name: '후지 파인픽스',
    year: '2000년대 · 허니컴 CCD',
    note: '후지 특유의 진한 초록과 하늘, 맑은 피부',
    body: Color(0xFF2B2B2E),
    exposure: 1.02,
    contrast: 1.1,
    saturation: 1.22,
    gamma: 0.98,
    shadowTint: [-2, 4, 8],
    highlightTint: [4, 4, 2],
    soft: 0.5,
    width: 1080,
    noise: 5,
  ),
  Dica(
    id: 'olympus',
    name: '올림푸스',
    year: '2000년대 · 코닥 CCD',
    note: '진한 색을 어둡게 눌러 필름 같은 깊은 색',
    body: Color(0xFF8E8A84),
    exposure: 0.98,
    contrast: 1.08,
    saturation: 1.12,
    shadowTint: [4, 2, -2],
    highlightTint: [8, 4, -6],
    satDarken: 0.35,
    soft: 0.5,
    width: 1080,
    noise: 6,
  ),
];

Dica dicaById(String? id) => dicas.firstWhere((d) => d.id == id, orElse: () => dicas.first);

/// 옛 디카 날짜: '26 12 18
String stampText(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return "'${two(t.year % 100)} ${two(t.month)} ${two(t.day)}";
}

class DevelopJob {
  final Uint8List bytes;
  final String dicaId;
  final bool stamp;
  final bool flash;
  final bool mono;
  final DateTime time;
  const DevelopJob(this.bytes, this.dicaId, this.stamp, this.flash, this.mono, this.time);
}

/// 사진 현상: 방향 바로잡기 → 3:4로 자르기 → 낮은 화소 → 기종 색 → 플래시 → 흐림·노이즈 → 날짜 → JPEG.
Uint8List develop(DevelopJob j) {
  final d = dicaById(j.dicaId);
  var im = img.decodeImage(j.bytes)!;
  im = img.bakeOrientation(im);
  final targetW = (im.height * 3 / 4).round();
  if (im.width > targetW) {
    im = img.copyCrop(im, x: (im.width - targetW) ~/ 2, y: 0, width: targetW, height: im.height);
  } else {
    final targetH = (im.width * 4 / 3).round();
    if (im.height > targetH) im = img.copyCrop(im, x: 0, y: (im.height - targetH) ~/ 2, width: im.width, height: targetH);
  }
  if (im.width > d.width) im = img.copyResize(im, width: d.width, interpolation: img.Interpolation.average);

  final exp = d.exposure * (j.flash ? 1.06 : 1.0);
  final invGamma = 1 / d.gamma;
  for (final p in im) {
    var r = p.r / 255.0, g = p.g / 255.0, b = p.b / 255.0;
    // 노출 (넘치면 날아감)
    r *= exp;
    g *= exp;
    b *= exp;
    // 대비
    r = (r - 0.5) * d.contrast + 0.5;
    g = (g - 0.5) * d.contrast + 0.5;
    b = (b - 0.5) * d.contrast + 0.5;
    // 채도
    final l = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    var s = d.saturation;
    if (j.mono) s = 0;
    r = l + (r - l) * s;
    g = l + (g - l) * s;
    b = l + (b - l) * s;
    // 진한 색 누르기
    if (d.satDarken > 0 && !j.mono) {
      final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
      final k = 1 - d.satDarken * (mx - mn).clamp(0.0, 1.0) * 0.5;
      r *= k;
      g *= k;
      b *= k;
    }
    // 감마
    r = math.pow(r.clamp(0.0, 1.0), invGamma).toDouble();
    g = math.pow(g.clamp(0.0, 1.0), invGamma).toDouble();
    b = math.pow(b.clamp(0.0, 1.0), invGamma).toDouble();
    // 어두운 곳·밝은 곳 색 기운
    if (!j.mono) {
      final lum = (0.2126 * r + 0.7152 * g + 0.0722 * b).clamp(0.0, 1.0);
      final sh = (1 - lum) * (1 - lum), hi = lum * lum;
      r += (d.shadowTint[0] * sh + d.highlightTint[0] * hi) / 255;
      g += (d.shadowTint[1] * sh + d.highlightTint[1] * hi) / 255;
      b += (d.shadowTint[2] * sh + d.highlightTint[2] * hi) / 255;
    }
    p
      ..r = (r * 255).clamp(0, 255)
      ..g = (g * 255).clamp(0, 255)
      ..b = (b * 255).clamp(0, 255);
  }
  // 작은 플래시: 가운데 밝고 가장자리 어두움
  im = img.vignette(im, start: j.flash ? 0.3 : 0.55, end: 1.25, amount: j.flash ? 0.6 : 0.3);
  if (d.soft > 0) im = img.gaussianBlur(im, radius: d.soft.ceil());
  im = img.noise(im, d.noise);
  if (j.stamp) _drawStamp(im, stampText(j.time));
  return img.encodeJpg(im, quality: 85);
}

/// 주황 날짜를 작게 그린 뒤 키워서 붙인다(옛 디카처럼 두툼하고 살짝 번지게).
void _drawStamp(img.Image im, String text) {
  final w = text.length * 15 + 16;
  const h = 34;
  final small = img.Image(width: w, height: h, numChannels: 4);
  img.drawString(small, text, font: img.arial24, x: 6, y: 4, color: img.ColorRgba8(255, 138, 42, 255));
  final scale = im.width / 760;
  final big = img.copyResize(small, width: (w * scale).round(), height: (h * scale).round(), interpolation: img.Interpolation.linear);
  final glow = img.gaussianBlur(big.clone(), radius: (3 * scale).round());
  final x = im.width - big.width - (im.width * 0.04).round();
  final y = im.height - big.height - (im.height * 0.035).round();
  img.compositeImage(im, glow, dstX: x, dstY: y, blend: img.BlendMode.screen);
  img.compositeImage(im, big, dstX: x, dstY: y);
}
