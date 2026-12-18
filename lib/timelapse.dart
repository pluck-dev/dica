import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

import 'look.dart';

/// 촬영 과정 한 장면(작은 RGB). 그때 화면에 보이던 카운트다운·셔터도 같이 기억한다.
class TlFrame {
  final Uint8List rgb;
  final int w;
  final int h;
  final int count; // 0 = 숫자 없음
  final bool flash; // 셔터 순간
  final int shot; // 몇 번째 컷을 찍는 중인지 (1부터)
  const TlFrame(this.rgb, this.w, this.h, {this.count = 0, this.flash = false, this.shot = 0});
}

/// 카메라 영상 흐름에서 0.3초마다 한 장씩 작게 떠 둔다(인생네컷 기계의 촬영 영상처럼).
class TimelapseRecorder {
  final int sensorOrientation;
  final bool mirror;
  final int targetW;
  final frames = <TlFrame>[];
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  int count = 0;
  bool flashNext = false;
  int shot = 0;
  static const maxFrames = 160;

  TimelapseRecorder({required this.sensorOrientation, required this.mirror, this.targetW = 240});

  void onImage(CameraImage im) {
    final now = DateTime.now();
    if (!flashNext && now.difference(_last).inMilliseconds < 300) return;
    if (frames.length >= maxFrames) frames.removeAt(1); // 너무 길면 앞쪽을 솎는다
    _last = now;
    try {
      final f = _convert(im);
      if (f != null) frames.add(f);
    } catch (_) {}
    flashNext = false;
  }

  TlFrame? _convert(CameraImage im) {
    final sw = im.width, sh = im.height;
    final rot = sensorOrientation % 360;
    final portrait = rot == 90 || rot == 270;
    final ow0 = portrait ? sh : sw, oh0 = portrait ? sw : sh;
    final step = math.max(1, (ow0 / targetW).floor());
    final ow = ow0 ~/ step, oh = oh0 ~/ step;
    final out = Uint8List(ow * oh * 3);
    final yuv = im.format.group == ImageFormatGroup.yuv420 || im.planes.length >= 3;
    final nv21 = im.format.group == ImageFormatGroup.nv21;
    for (var oy = 0; oy < oh; oy++) {
      for (var ox0 = 0; ox0 < ow; ox0++) {
        final ox = mirror ? ow - 1 - ox0 : ox0;
        final px = ox * step, py = oy * step; // 세운 화면 좌표
        int sx, sy;
        switch (rot) {
          case 90:
            sx = py;
            sy = sh - 1 - px;
          case 270:
            sx = sw - 1 - py;
            sy = px;
          case 180:
            sx = sw - 1 - px;
            sy = sh - 1 - py;
          default:
            sx = px;
            sy = py;
        }
        int r, g, b;
        if (nv21 && im.planes.length == 1) {
          final p = im.planes[0];
          final y = p.bytes[sy * p.bytesPerRow + sx];
          final uvBase = sw * sh + (sy >> 1) * sw + (sx & ~1);
          final v = p.bytes[uvBase] - 128, u = p.bytes[uvBase + 1] - 128;
          (r, g, b) = _yuv(y, u, v);
        } else if (yuv) {
          final yp = im.planes[0], up = im.planes[1], vp = im.planes[2];
          final y = yp.bytes[sy * yp.bytesPerRow + sx];
          final ups = up.bytesPerPixel ?? 1;
          final ui = (sy >> 1) * up.bytesPerRow + (sx >> 1) * ups;
          final vi = (sy >> 1) * vp.bytesPerRow + (sx >> 1) * (vp.bytesPerPixel ?? 1);
          (r, g, b) = _yuv(y, up.bytes[ui] - 128, vp.bytes[vi] - 128);
        } else {
          // BGRA (iOS)
          final p = im.planes[0];
          final i = sy * p.bytesPerRow + sx * 4;
          b = p.bytes[i];
          g = p.bytes[i + 1];
          r = p.bytes[i + 2];
        }
        final o = (oy * ow + ox0) * 3;
        out[o] = r;
        out[o + 1] = g;
        out[o + 2] = b;
      }
    }
    return TlFrame(out, ow, oh, count: count, flash: flashNext, shot: shot);
  }

  static (int, int, int) _yuv(int y, int u, int v) {
    final r = (y + 1.402 * v).round().clamp(0, 255);
    final g = (y - 0.344 * u - 0.714 * v).round().clamp(0, 255);
    final b = (y + 1.772 * u).round().clamp(0, 255);
    return (r, g, b);
  }
}

class GifJob {
  final List<TlFrame> frames;
  final String filmId;
  final Uint8List? finalJpeg; // 마지막에 보여 줄 완성 프레임
  final int total;
  const GifJob(this.frames, this.filmId, this.finalJpeg, this.total);
}

/// 촬영 과정을 빨리감기한 움짤: 필름 색을 입히고, 카운트다운·셔터 번쩍임·컷 번호를 그려 넣고, 끝에 완성 프레임을 보여 준다.
Uint8List makeTimelapseGif(GifJob j) {
  final f = filmById(j.filmId);
  if (j.frames.isEmpty) throw StateError('촬영 영상이 없어요');
  final w = j.frames.first.w, h = j.frames.first.h;
  final enc = img.GifEncoder(repeat: 0, samplingFactor: 30, dither: img.DitherKernel.none);
  final font = img.arial48;
  for (final fr in j.frames) {
    if (fr.w != w || fr.h != h) continue;
    var im = img.Image.fromBytes(width: w, height: h, bytes: fr.rgb.buffer, numChannels: 3);
    im = finishLook(im, f, light: true, seed: fr.hashCode);
    if (fr.flash) img.fill(im, color: img.ColorRgb8(255, 255, 255));
    if (fr.count > 0 && !fr.flash) {
      final t = '${fr.count}';
      img.drawString(im, t, font: font, x: (w - 26 * t.length) ~/ 2 + 2, y: h ~/ 2 - 22, color: img.ColorRgb8(0, 0, 0));
      img.drawString(im, t, font: font, x: (w - 26 * t.length) ~/ 2, y: h ~/ 2 - 24, color: img.ColorRgb8(255, 255, 255));
    }
    // 위쪽 표시: ▶▶ 3/8
    img.fillRect(im, x1: 0, y1: 0, x2: w, y2: 18, color: img.ColorRgba8(0, 0, 0, 110));
    img.drawString(im, '>> x4', font: img.arial14, x: 6, y: 2, color: img.ColorRgb8(255, 138, 42));
    if (fr.shot > 0) img.drawString(im, '${fr.shot}/${j.total}', font: img.arial14, x: w - 40, y: 2, color: img.ColorRgb8(255, 255, 255));
    enc.addFrame(im, duration: fr.flash ? 12 : 8);
  }
  if (j.finalJpeg != null) {
    final fin = img.decodeJpg(j.finalJpeg!)!;
    final k = math.min((w - 16) / fin.width, (h - 16) / fin.height);
    final small = img.copyResize(fin, width: (fin.width * k).round(), height: (fin.height * k).round(), interpolation: img.Interpolation.average);
    final card = img.Image(width: w, height: h);
    img.fill(card, color: img.ColorRgb8(233, 235, 236));
    img.compositeImage(card, small, dstX: (w - small.width) ~/ 2, dstY: (h - small.height) ~/ 2);
    enc.addFrame(card, duration: 250);
  }
  return enc.finish()!;
}
