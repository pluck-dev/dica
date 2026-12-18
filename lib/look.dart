import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:image/image.dart' as img;

/// 필름 하나 = 색 설정 묶음.
/// 기종별 공식 색 설정값은 공개된 게 없어서, 리뷰·기사에 나온 경향을 값으로 옮겼다.
class Film {
  final String id;
  final String code; // 키오스크 표기: FILM A
  final String name; // 한국어 이름
  final String mood; // 한 줄 느낌
  final double exposure; // 1 = 그대로. 크면 하이라이트가 잘 날아감
  final double contrast;
  final double saturation;
  final double gamma; // <1 밝게
  final List<double> shadowTint; // 어두운 곳에 더할 RGB
  final List<double> highlightTint; // 밝은 곳에 더할 RGB
  final double satDarken; // 진한 색을 어둡게 누르기 (올림푸스)
  final double fade; // 검정을 들어 올려 빛바랜 느낌 (0~40)
  final bool mono;
  final double soft; // 흐림 (옛 렌즈·낮은 화소)
  final int width; // 저장 가로 화소 (세로는 4:3)
  final double noise;
  const Film({
    required this.id,
    required this.code,
    required this.name,
    required this.mood,
    this.exposure = 1,
    this.contrast = 1,
    this.saturation = 1,
    this.gamma = 1,
    this.shadowTint = const [0, 0, 0],
    this.highlightTint = const [0, 0, 0],
    this.satDarken = 0,
    this.fade = 0,
    this.mono = false,
    this.soft = 0,
    this.width = 1080,
    this.noise = 5,
  });

  /// 찍기 전 화면에 씌우는 근사 색 (실제 사진은 develop에서 만든다).
  List<double> get previewMatrix {
    final s = mono ? 0.0 : saturation;
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
    final k = (255 - fade) / 255;
    final c = contrast * exposure * k;
    final t = 128 * (1 - contrast) * k + fade;
    List<double> row(double a, double b, double d, int i) =>
        [a * c, b * c, d * c, 0, t + (mono ? 0 : (shadowTint[i] + highlightTint[i]) / 2)];
    return [...row(sr + s, sg, sb, 0), ...row(sr, sg + s, sb, 1), ...row(sr, sg, sb + s, 2), 0, 0, 0, 1, 0];
  }

  /// 카드에 보일 색 견본 (어두운 곳·중간·밝은 곳).
  List<Color> get swatch {
    Color at(double v) {
      final p = _grade([v, v * 0.92, v * 0.85], this, false);
      return Color.fromARGB(255, (p[0] * 255).round(), (p[1] * 255).round(), (p[2] * 255).round());
    }

    return [at(0.18), at(0.5), at(0.85)];
  }
}

enum Body { compact, slim, bridge }

class Camera {
  final String id;
  final String code; // > CW 07 <
  final String model; // 실제로 참고한 기종
  final String tagEn; // NATURAL / CLEAR AESTHETIC
  final String desc; // 한국어 한 줄
  final Color color;
  final Body body;
  final List<Film> films;
  const Camera({
    required this.id,
    required this.code,
    required this.model,
    required this.tagEn,
    required this.desc,
    required this.color,
    required this.body,
    required this.films,
  });
}

const cameras = <Camera>[
  Camera(
    id: 'sony',
    code: 'CW 07',
    model: 'SONY CYBER-SHOT W',
    tagEn: 'WARM SKIN\nCCD ORIGINAL',
    desc: 'CCD 감성의 대표 / 주황빛 피부 / 초록 그림자',
    color: Color(0xFFCDD0D5),
    body: Body.slim,
    films: [
      Film(id: 'sony_w', code: 'A', name: 'CCD 오리지널', mood: '따뜻한 피부, 어두운 곳에 초록 기운',
          exposure: 1.06, contrast: 1.12, saturation: 1.15, shadowTint: [-4, 8, 0], highlightTint: [14, 6, -10], soft: 0.6, noise: 6),
      Film(id: 'sony_blue', code: 'B', name: '블루 아워', mood: '해 질 녘처럼 푸르스름하게',
          exposure: 1.02, contrast: 1.08, saturation: 1.05, shadowTint: [-6, 2, 14], highlightTint: [0, 4, 10], soft: 0.6, noise: 6),
    ],
  ),
  Camera(
    id: 'canon',
    code: 'IX 750',
    model: 'CANON IXUS',
    tagEn: 'CLEAR SKIN\nSOFT PINK',
    desc: '자연스러운 피부 / 그림자에 살짝 자줏빛',
    color: Color(0xFFE6E2DA),
    body: Body.compact,
    films: [
      Film(id: 'canon_ixus', code: 'A', name: '맑은 피부', mood: '예쁜 피부색, 깔끔한 밝기',
          exposure: 1.03, contrast: 1.06, saturation: 1.08, gamma: 0.96, shadowTint: [8, -2, 8], highlightTint: [6, 3, 0], soft: 0.4, noise: 4),
      Film(id: 'canon_pink', code: 'B', name: '핑크 무드', mood: '전체가 분홍빛으로 사랑스럽게',
          exposure: 1.06, contrast: 0.98, saturation: 1.0, gamma: 0.94, shadowTint: [14, -2, 10], highlightTint: [12, 2, 4], fade: 10, soft: 0.6, noise: 4),
    ],
  ),
  Camera(
    id: 'kodak',
    code: 'KC 713',
    model: 'KODAK EASYSHARE C',
    tagEn: 'GLOW\nGOLDEN BLOOM',
    desc: '따뜻한 금빛 / 밝은 곳이 살짝 날아감 / 부드러움',
    color: Color(0xFF38383B),
    body: Body.compact,
    films: [
      Film(id: 'kodak_c', code: 'A', name: '골드', mood: '노을빛 따뜻함, 뽀얗게 번지는 빛',
          exposure: 1.14, contrast: 0.94, saturation: 1.05, gamma: 0.94, shadowTint: [10, 4, -6], highlightTint: [16, 8, -14], soft: 1.0, width: 960, noise: 7),
      Film(id: 'kodak_fade', code: 'B', name: '빛바랜 앨범', mood: '오래된 앨범 속 사진처럼',
          exposure: 1.08, contrast: 0.9, saturation: 0.85, shadowTint: [12, 6, -4], highlightTint: [10, 6, -12], fade: 28, soft: 1.0, width: 960, noise: 8),
    ],
  ),
  Camera(
    id: 'lumix',
    code: 'FX 33',
    model: 'PANASONIC LUMIX FX',
    tagEn: 'DEEP CONTRAST\nBOLD LIGHT',
    desc: '라이카 렌즈 / 또렷한 윤곽 / 진한 명암',
    color: Color(0xFFB9BDC3),
    body: Body.slim,
    films: [
      Film(id: 'lumix_fx', code: 'A', name: '선명', mood: '산뜻하고 또렷한 색',
          contrast: 1.16, saturation: 1.2, shadowTint: [0, 0, 6], highlightTint: [2, 2, 0], noise: 4),
      Film(id: 'lumix_deep', code: 'B', name: '딥 콘트라스트', mood: '검정은 깊게, 빛은 강하게',
          exposure: 1.04, contrast: 1.32, saturation: 1.05, gamma: 1.08, shadowTint: [0, 2, 6], highlightTint: [8, 4, 0], noise: 6),
    ],
  ),
  Camera(
    id: 'fuji',
    code: 'FP HC',
    model: 'FUJIFILM FINEPIX',
    tagEn: 'NATURAL\nCLEAR GREEN',
    desc: '진한 초록과 하늘 / 맑은 피부',
    color: Color(0xFF2C2C2F),
    body: Body.bridge,
    films: [
      Film(id: 'fuji_finepix', code: 'A', name: '내추럴', mood: '맑은 하늘과 초록',
          exposure: 1.02, contrast: 1.1, saturation: 1.22, gamma: 0.98, shadowTint: [-2, 4, 8], highlightTint: [4, 4, 2], soft: 0.5, noise: 5),
      Film(id: 'fuji_chrome', code: 'B', name: '클래식 크롬', mood: '채도는 낮게, 그림자는 단단하게',
          exposure: 1.0, contrast: 1.18, saturation: 0.78, shadowTint: [0, 2, 6], highlightTint: [8, 6, -2], soft: 0.5, noise: 6),
    ],
  ),
  Camera(
    id: 'olympus',
    code: 'AMB 99',
    model: 'OLYMPUS CAMEDIA',
    tagEn: 'AMBIENT\nRAW DEPTH',
    desc: '깊은 색 / 빛과 그림자의 대비 / 모노톤',
    color: Color(0xFF8E8A84),
    body: Body.bridge,
    films: [
      Film(id: 'olympus', code: 'A', name: '딥 컬러', mood: '진한 색을 눌러 필름처럼 깊게',
          exposure: 0.98, contrast: 1.08, saturation: 1.12, shadowTint: [4, 2, -2], highlightTint: [8, 4, -6], satDarken: 0.35, soft: 0.5, noise: 6),
      Film(id: 'olympus_mono', code: 'B', name: '앰비언트 모노', mood: '모노톤의 차분한 질감',
          exposure: 1.04, contrast: 1.22, mono: true, fade: 12, soft: 0.6, noise: 10),
    ],
  ),
];

Film filmById(String? id) {
  for (final c in cameras) {
    for (final f in c.films) {
      if (f.id == id) return f;
    }
  }
  return cameras.first.films.first;
}

/// 옛 디카 날짜: '26 12 18
String stampText(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return "'${two(t.year % 100)} ${two(t.month)} ${two(t.day)}";
}

class DevelopJob {
  final Uint8List bytes;
  final String filmId;
  final bool stamp;
  final bool flash;
  final DateTime time;
  /// 셀카는 화면에 보이던 대로 좌우를 뒤집는다(거울처럼).
  final bool mirror;
  const DevelopJob(this.bytes, this.filmId, this.stamp, this.flash, this.time, {this.mirror = false});
}

/// 한 픽셀(0~1 RGB)에 필름 색을 입힌다. 결과도 0~1로 자른다(넘쳐서 색이 뒤집히지 않게).
List<double> _grade(List<double> c, Film f, bool flash) {
  final exp = f.exposure * (flash ? 1.06 : 1.0);
  var r = c[0] * exp, g = c[1] * exp, b = c[2] * exp;
  r = (r - 0.5) * f.contrast + 0.5;
  g = (g - 0.5) * f.contrast + 0.5;
  b = (b - 0.5) * f.contrast + 0.5;
  final l = 0.2126 * r + 0.7152 * g + 0.0722 * b;
  final s = f.mono ? 0.0 : f.saturation;
  r = l + (r - l) * s;
  g = l + (g - l) * s;
  b = l + (b - l) * s;
  if (f.satDarken > 0 && !f.mono) {
    final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
    final k = 1 - f.satDarken * (mx - mn).clamp(0.0, 1.0) * 0.5;
    r *= k;
    g *= k;
    b *= k;
  }
  final ig = 1 / f.gamma;
  r = math.pow(r.clamp(0.0, 1.0), ig).toDouble();
  g = math.pow(g.clamp(0.0, 1.0), ig).toDouble();
  b = math.pow(b.clamp(0.0, 1.0), ig).toDouble();
  if (!f.mono) {
    final lum = (0.2126 * r + 0.7152 * g + 0.0722 * b).clamp(0.0, 1.0);
    final sh = (1 - lum) * (1 - lum), hi = lum * lum;
    r += (f.shadowTint[0] * sh + f.highlightTint[0] * hi) / 255;
    g += (f.shadowTint[1] * sh + f.highlightTint[1] * hi) / 255;
    b += (f.shadowTint[2] * sh + f.highlightTint[2] * hi) / 255;
  }
  if (f.fade > 0) {
    final k = f.fade / 255;
    r = k + r * (1 - k);
    g = k + g * (1 - k);
    b = k + b * (1 - k);
  }
  return [r.clamp(0.0, 1.0), g.clamp(0.0, 1.0), b.clamp(0.0, 1.0)];
}

/// 사진 현상: 방향 바로잡기 → 3:4로 자르기 → 낮은 화소 → 필름 색 → 플래시 → 흐림·노이즈 → 날짜 → JPEG.
Uint8List develop(DevelopJob j) {
  final f = filmById(j.filmId);
  var im = img.decodeImage(j.bytes)!;
  im = img.bakeOrientation(im);
  if (j.mirror) im = img.flipHorizontal(im);
  final targetW = (im.height * 3 / 4).round();
  if (im.width > targetW) {
    im = img.copyCrop(im, x: (im.width - targetW) ~/ 2, y: 0, width: targetW, height: im.height);
  } else {
    final targetH = (im.width * 4 / 3).round();
    if (im.height > targetH) im = img.copyCrop(im, x: 0, y: (im.height - targetH) ~/ 2, width: im.width, height: targetH);
  }
  if (im.width > f.width) im = img.copyResize(im, width: f.width, interpolation: img.Interpolation.average);
  // 8비트 RGB로 맞춘다(알파·16비트 사진에서 채널 범위가 달라지지 않게).
  if (im.numChannels != 3 || im.bitsPerChannel != 8) im = im.convert(format: img.Format.uint8, numChannels: 3);

  for (final p in im) {
    final o = _grade([p.r / 255.0, p.g / 255.0, p.b / 255.0], f, j.flash);
    p
      ..r = (o[0] * 255).round()
      ..g = (o[1] * 255).round()
      ..b = (o[2] * 255).round();
  }
  im = img.vignette(im, start: j.flash ? 0.3 : 0.55, end: 1.25, amount: j.flash ? 0.6 : 0.3);
  if (f.soft > 0) im = img.gaussianBlur(im, radius: f.soft.ceil());
  im = img.noise(im, f.noise);
  if (j.stamp) _drawStamp(im, stampText(j.time));
  return img.encodeJpg(im, quality: 88);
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

/// RGBA 원본(Flutter로 합친 프레임)을 JPEG로.
class EncodeJob {
  final Uint8List rgba;
  final int width;
  final int height;
  const EncodeJob(this.rgba, this.width, this.height);
}

Uint8List encodeRgba(EncodeJob j) {
  final im = img.Image.fromBytes(width: j.width, height: j.height, bytes: j.rgba.buffer, numChannels: 4, order: img.ChannelOrder.rgba);
  return img.encodeJpg(im.convert(numChannels: 3), quality: 92);
}

/// 찍은 컷들을 이어 붙인 움짤(GIF). 인생네컷 기계가 주는 영상처럼.
Uint8List makeGif(List<Uint8List> shots) {
  final enc = img.GifEncoder(repeat: 0, samplingFactor: 20);
  for (final b in shots) {
    var im = img.decodeJpg(b)!;
    im = img.copyResize(im, width: 360, interpolation: img.Interpolation.average);
    enc.addFrame(im, duration: 45);
  }
  return enc.finish()!;
}
