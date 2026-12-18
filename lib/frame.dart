import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'look.dart';

/// 인생네컷식 프레임 배치.
class Layout {
  final String id;
  final String code;
  final String name;
  final int cols;
  final int rows;
  final double w;
  final double h;
  final double margin;
  final double gap;
  final double footer;
  /// 인화지 한 장에 같은 스트립을 몇 줄 넣는지(인생네컷은 두 줄을 잘라 나눠 가짐).
  final int copies;
  const Layout(this.id, this.code, this.name, this.cols, this.rows, this.w, this.h, {this.margin = 36, this.gap = 16, this.footer = 200, this.copies = 1});

  int get cuts => cols * rows;
  bool get single => cuts == 1;
  /// 한 줄(복사본 하나)의 폭.
  double get unitW => w / copies;
  double get cellW => (unitW - margin * 2 - gap * (cols - 1)) / cols;
  double get cellH => single ? h : (h - margin - footer - gap * (rows - 1)) / rows;
  /// 한 칸의 가로/세로. 촬영 화면과 현상 자르기가 이 비율을 따라야 찍힌 그대로 칸에 들어간다.
  double get cellAspect => cellW / cellH;
  Rect cell(int i) {
    if (single) return Rect.fromLTWH(0, 0, w, h);
    final c = i % cols, r = i ~/ cols;
    return Rect.fromLTWH(margin + c * (cellW + gap), margin + r * (cellH + gap), cellW, cellH);
  }
}

const layouts = <Layout>[
  Layout('single', '1 CUT', '디카 한 장', 1, 1, 810, 1080),
  Layout('strip4', '4 CUTS', '인생네컷 스트립', 1, 4, 600, 1800),
  Layout('pair', '4 CUTS ×2', '두 줄 인화지', 1, 4, 1200, 1800, copies: 2),
  Layout('two', '2 CUTS', '두 컷 세로', 1, 2, 600, 1000, footer: 170),
  Layout('grid4', '2×2', '네 컷 바둑판', 2, 2, 1200, 1700, margin: 40, gap: 20, footer: 220),
  Layout('grid6', '6 CUTS', '여섯 컷', 2, 3, 1200, 1800, margin: 40, gap: 20, footer: 220),
];

class FrameColor {
  final String name;
  final Color bg;
  final Color ink;
  const FrameColor(this.name, this.bg, this.ink);
}

const frameColors = <FrameColor>[
  FrameColor('화이트', Color(0xFFFAFAF6), Color(0xFF1E1E1E)),
  FrameColor('블랙', Color(0xFF151515), Color(0xFFF2F2F2)),
  FrameColor('크림', Color(0xFFF1E6D0), Color(0xFF4A3B2A)),
  FrameColor('민트', Color(0xFFCFE3DA), Color(0xFF23453A)),
  FrameColor('핑크', Color(0xFFF5D7DC), Color(0xFF5A2F38)),
  FrameColor('딥틸', Color(0xFF1F4B57), Color(0xFFE8F1F2)),
];

/// 현상한 사진들을 프레임에 앉혀 한 장의 JPEG로.
Future<Uint8List> compose(List<Uint8List> shots, Layout l, FrameColor fc, {required Camera cam, required Film film, required DateTime time, String message = ''}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec, Rect.fromLTWH(0, 0, l.w, l.h));
  canvas.drawRect(Rect.fromLTWH(0, 0, l.w, l.h), Paint()..color = fc.bg);
  for (var i = 0; i < shots.length && i < l.cuts; i++) {
    final codec = await ui.instantiateImageCodec(shots[i]);
    final im = (await codec.getNextFrame()).image;
    for (var k = 0; k < l.copies; k++) {
      final dst = l.cell(i).shift(Offset(k * l.unitW, 0));
      // 가운데를 잘라 칸을 채운다
      final sw = im.width.toDouble(), sh = im.height.toDouble();
      final scale = (dst.width / sw) > (dst.height / sh) ? dst.width / sw : dst.height / sh;
      final cw = dst.width / scale, ch = dst.height / scale;
      final src = Rect.fromLTWH((sw - cw) / 2, (sh - ch) / 2, cw, ch);
      canvas.drawImageRect(im, src, dst, Paint()..filterQuality = FilterQuality.high);
    }
    im.dispose();
  }
  if (!l.single) {
    final top = l.h - l.footer;
    // 글자 크기·줄 간격 기준: 폭과 아래 띠 높이 중 작은 쪽에 맞춘다(넘치거나 겹치지 않게).
    final s = math.min(l.unitW / 600, l.footer / 170);
    final u = s;
    void text(String t, double y, double size, {bool bold = false, double spacing = 1, String family = 'Galmuri', double opacity = 1}) {
      final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(fontFamily: family, fontSize: size * s, color: fc.ink.withValues(alpha: opacity), fontWeight: bold ? FontWeight.w700 : FontWeight.w400, letterSpacing: spacing * s)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: l.unitW - 20);
      for (var k = 0; k < l.copies; k++) {
        tp.paint(canvas, Offset(k * l.unitW + (l.unitW - tp.width) / 2, top + y * u));
      }
    }

    final d = '${time.year}.${time.month.toString().padLeft(2, '0')}.${time.day.toString().padLeft(2, '0')}';
    final msg = message.trim();
    if (msg.isEmpty) {
      text('D I C A', 34, 40, bold: true, family: 'Galmuri14', spacing: 6);
      text('> ${cam.code} · FILM ${film.code} <', 96, 17, opacity: 0.75);
      text(d, 128, 17, opacity: 0.75);
    } else {
      text(msg, 30, 30, bold: true, spacing: 1);
      text('D I C A', 96, 18, bold: true, family: 'Galmuri14', spacing: 4, opacity: 0.85);
      text('${cam.code} · FILM ${film.code} · $d', 130, 14, opacity: 0.7);
    }
  }
  final pic = rec.endRecording();
  final out = await pic.toImage(l.w.round(), l.h.round());
  final raw = (await out.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  out.dispose();
  return compute(encodeRgba, EncodeJob(raw.buffer.asUint8List(), l.w.round(), l.h.round()));
}

/// 고르기 화면의 작은 프레임 그림.
class LayoutThumb extends StatelessWidget {
  final Layout layout;
  final FrameColor color;
  final double height;
  const LayoutThumb({super.key, required this.layout, required this.color, this.height = 120});

  @override
  Widget build(BuildContext context) {
    final l = layout;
    final k = height / l.h;
    return SizedBox(
      width: l.w * k,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: l.single ? const Color(0xFF6B7F86) : color.bg,
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: Stack(children: [
          if (!l.single)
            for (var c = 0; c < l.copies; c++) ...[
              for (var i = 0; i < l.cuts; i++)
                Positioned.fromRect(
                  rect: Rect.fromLTWH((l.cell(i).left + c * l.unitW) * k, l.cell(i).top * k, l.cell(i).width * k, l.cell(i).height * k),
                  child: Container(color: const Color(0xFF8A9DA3)),
                ),
              Positioned(
                left: c * l.unitW * k,
                width: l.unitW * k,
                bottom: l.footer * k * 0.45,
                child: Text('DICA', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Galmuri14', fontSize: (l.unitW * k * 0.13).clamp(5, 14), color: color.ink, letterSpacing: 1)),
              ),
            ],
          if (l.single)
            Positioned(
              right: 4,
              bottom: 4,
              child: Text("'26", style: TextStyle(fontSize: height * 0.08, color: const Color(0xFFFF8A2A), fontWeight: FontWeight.w700)),
            ),
        ]),
      ),
    );
  }
}
