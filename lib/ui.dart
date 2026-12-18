import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'look.dart';

// 모든 화면이 같은 키오스크 종이 색·도트 글씨·> 괄호 < 버튼을 쓴다.
const kPaper = Color(0xFFE9EBEC);
const kCard = Color(0xFFF6F7F7);
const kInk = Color(0xFF242628);
const kMute = Color(0xFF8C9296);
const kLine = Color(0x1F000000);
const kTeal = Color(0xFF1E4552);
const kOrange = Color(0xFFFF8A2A);
const kFont = 'Galmuri';

TextStyle mono(double size, {Color color = kInk, bool bold = false, double spacing = 0.5, double? height}) =>
    TextStyle(fontFamily: kFont, fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, letterSpacing: spacing, height: height);

TextStyle title(double size, {Color color = kInk}) => mono(size, color: color, bold: true, spacing: 3).copyWith(fontFamily: 'Galmuri14');

void tick() => HapticFeedback.selectionClick();

/// > TEXT < 버튼
class BracketButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool filled;
  final double size;
  const BracketButton(this.text, {super.key, this.onTap, this.filled = false, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              tick();
              onTap!();
            },
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: size * 0.9, vertical: size * 0.5),
          decoration: BoxDecoration(color: filled ? kInk : Colors.white, border: Border.all(color: filled ? kInk : kLine)),
          child: Text('>  $text  <', textAlign: TextAlign.center, style: mono(size, color: filled ? Colors.white : kInk, bold: true, spacing: 1.5)),
        ),
      ),
    );
  }
}

/// 작은 선택 칩 (검정 = 선택)
class Pick extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final IconData? icon;
  const Pick(this.label, {super.key, required this.on, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          tick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: on ? kInk : Colors.white, border: Border.all(color: on ? kInk : kLine)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 16, color: on ? Colors.white : kInk), const SizedBox(width: 5)],
            Text(label, style: mono(13, color: on ? Colors.white : kInk, bold: on)),
          ]),
        ),
      );
}

/// 위쪽 단계 줄.
class StepBar extends StatelessWidget {
  final List<String> steps;
  final int current;
  const StepBar({super.key, required this.steps, required this.current});

  static const booth = ['CAMERA', 'FRAME', 'SHOOT', 'SELECT', 'FINISH'];

  @override
  Widget build(BuildContext context) {
    const off = Color(0xFFB2B7BA);
    return Row(children: [
      for (var i = 0; i < steps.length; i++) ...[
        if (i > 0) Expanded(child: Container(height: 1, margin: const EdgeInsets.only(bottom: 14), color: i <= current ? kInk : off)),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: i < current ? kInk : (i == current ? Colors.white : Colors.transparent), border: Border.all(color: i <= current ? kInk : off, width: 1.4)),
            child: Text('${i + 1}', style: mono(11, color: i < current ? Colors.white : (i == current ? kInk : off), bold: true)),
          ),
          const SizedBox(height: 4),
          Text(steps[i], style: mono(9, color: i == current ? kInk : off, bold: i == current, spacing: 1)),
        ]),
      ],
    ]);
  }
}

/// 섹션 제목: FRAME ──────
class Section extends StatelessWidget {
  final String text;
  const Section(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          Text(text, style: mono(12, color: kMute, spacing: 2)),
          const SizedBox(width: 10),
          const Expanded(child: Divider(color: kLine, height: 1)),
        ]),
      );
}

/// 필름 색 견본 (필름 조각처럼).
class Swatch extends StatelessWidget {
  final Film film;
  final double width;
  final double height;
  const Swatch(this.film, {super.key, this.width = 70, this.height = 40});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
        color: const Color(0xFF151515),
        child: Row(children: [for (final c in film.swatch) Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 1), color: c))]),
      );
}

/// 디카 그림 (실제 제품 사진 대신 그린 것).
class CameraArt extends StatelessWidget {
  final Camera cam;
  final double width;
  const CameraArt({super.key, required this.cam, this.width = 130});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: width * 0.68,
        child: cam.photo
            ? Image.asset('assets/cams/${cam.id}.webp', fit: BoxFit.contain, filterQuality: FilterQuality.medium, errorBuilder: (_, _, _) => CustomPaint(painter: _CamPainter(cam)))
            : CustomPaint(painter: _CamPainter(cam)),
      );
}

class _CamPainter extends CustomPainter {
  final Camera cam;
  _CamPainter(this.cam);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final dark = cam.color.computeLuminance() < 0.25;
    final body = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(cam.color, Colors.white, 0.28)!, cam.color, Color.lerp(cam.color, Colors.black, 0.25)!],
      ).createShader(Offset.zero & s);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.black.withValues(alpha: 0.35);
    c.drawOval(Rect.fromLTWH(w * 0.08, h * 0.88, w * 0.84, h * 0.1), Paint()..color = Colors.black.withValues(alpha: 0.12)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    Rect r;
    switch (cam.body) {
      case Body.slim:
        r = Rect.fromLTWH(w * 0.06, h * 0.2, w * 0.88, h * 0.62);
      case Body.compact:
        r = Rect.fromLTWH(w * 0.08, h * 0.14, w * 0.84, h * 0.7);
      case Body.bridge:
      case Body.dslr:
        r = Rect.fromLTWH(w * 0.12, h * 0.16, w * 0.82, h * 0.68);
      case Body.rangefinder:
        r = Rect.fromLTWH(w * 0.06, h * 0.2, w * 0.88, h * 0.62);
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.right - w * 0.24, r.top - h * 0.06, w * 0.13, h * 0.08), const Radius.circular(3)), body);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(cam.body == Body.slim ? 6 : 10));
    c.drawRRect(rr, body);
    c.drawRRect(rr, edge);
    if (cam.body == Body.bridge || cam.body == Body.dslr) {
      final grip = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.04, h * 0.14, w * 0.2, h * 0.72), const Radius.circular(12));
      c.drawRRect(grip, Paint()..color = const Color(0xFF1D1D1F));
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + r.width * 0.1, r.top + r.height * 0.1, r.width * 0.2, r.height * 0.14), const Radius.circular(2)),
        Paint()..color = const Color(0xFFF4F4F0));
    c.drawCircle(Offset(r.left + r.width * 0.38, r.top + r.height * 0.17), r.height * 0.045, Paint()..color = const Color(0xFFE2463B));
    final lc = Offset(cam.body == Body.slim ? r.right - r.width * 0.28 : r.center.dx + r.width * 0.08, r.center.dy + r.height * 0.06);
    final lr = r.height * (cam.body == Body.bridge ? 0.42 : 0.36);
    c.drawCircle(lc, lr, Paint()..color = dark ? const Color(0xFF5A5A5E) : const Color(0xFFB9BCC0));
    c.drawCircle(lc, lr, edge);
    c.drawCircle(lc, lr * 0.8, Paint()..color = const Color(0xFF2A2A2D));
    c.drawCircle(lc, lr * 0.55, Paint()..shader = const RadialGradient(colors: [Color(0xFF4F6E9A), Color(0xFF101418)]).createShader(Rect.fromCircle(center: lc, radius: lr * 0.55)));
    c.drawCircle(lc.translate(-lr * 0.18, -lr * 0.2), lr * 0.12, Paint()..color = Colors.white.withValues(alpha: 0.7));
    c.drawRect(Rect.fromLTWH(r.left + r.width * 0.08, r.bottom - r.height * 0.16, r.width * 0.22, r.height * 0.04), Paint()..color = dark ? Colors.white38 : Colors.black26);
  }

  @override
  bool shouldRepaint(_CamPainter o) => o.cam != cam;
}

// ---------------- 미리보기에 씌우는 필름 질감 ----------------

ui.Image? _grainTile;

/// 입자 무늬 한 장(128px)을 만들어 둔다.
Future<ui.Image> grainTile() async {
  if (_grainTile != null) return _grainTile!;
  const n = 128;
  final rnd = math.Random(7);
  final px = Uint8List(n * n * 4);
  for (var i = 0; i < n * n; i++) {
    final v = rnd.nextBool() ? 255 : 0;
    px[i * 4] = v;
    px[i * 4 + 1] = v;
    px[i * 4 + 2] = v;
    px[i * 4 + 3] = (rnd.nextDouble() * 255).round();
  }
  final buf = await ui.ImmutableBuffer.fromUint8List(px);
  final desc = ui.ImageDescriptor.raw(buf, width: n, height: n, pixelFormat: ui.PixelFormat.rgba8888);
  final codec = await desc.instantiateCodec();
  _grainTile = (await codec.getNextFrame()).image;
  return _grainTile!;
}

/// 카메라 화면 위에 필름 색 + 흐림 + 비네팅 + 빛샘 + 입자를 씌운다(찍기 전에도 느낌이 보이게).
class FilmLook extends StatefulWidget {
  final Film film;
  final Widget child;
  final bool flash;
  const FilmLook({super.key, required this.film, required this.child, this.flash = false});

  @override
  State<FilmLook> createState() => _FilmLookState();
}

class _FilmLookState extends State<FilmLook> with SingleTickerProviderStateMixin {
  ui.Image? _grain;
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void initState() {
    super.initState();
    grainTile().then((g) {
      if (mounted) setState(() => _grain = g);
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.film;
    Widget view = ColorFiltered(colorFilter: ColorFilter.matrix(f.previewMatrix), child: widget.child);
    final blur = f.soft * 0.9 + (1440 / f.res - 1) * 0.35;
    if (blur > 0.15) view = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: view);
    final vig = f.vignette + (widget.flash ? 0.3 : 0);
    return Stack(fit: StackFit.expand, children: [
      view,
      IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(radius: 0.95, colors: [Colors.transparent, Colors.black.withValues(alpha: (vig * 1.4).clamp(0.0, 0.85))], stops: const [0.55, 1]),
          ),
        ),
      ),
      if (f.leak > 0)
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [const Color(0xFFFF7A2A).withValues(alpha: f.leak * 0.7), Colors.transparent], stops: const [0, 0.4]),
            ),
          ),
        ),
      if (_grain != null && f.grain > 0.025)
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _t,
            builder: (_, _) => CustomPaint(painter: _GrainPainter(_grain!, (f.grain * 2.6).clamp(0.0, 0.32), f.grainSize, (_t.value * 9).floor())),
          ),
        ),
    ]);
  }
}

class _GrainPainter extends CustomPainter {
  final ui.Image tile;
  final double opacity;
  final double size;
  final int frame;
  _GrainPainter(this.tile, this.opacity, this.size, this.frame);

  @override
  void paint(Canvas c, Size s) {
    final m = Matrix4.identity()
      ..translateByDouble(frame * 37.0, frame * 53.0, 0, 1)
      ..scaleByDouble(size, size, 1, 1);
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = ImageShader(tile, TileMode.repeated, TileMode.repeated, m.storage)
        ..blendMode = BlendMode.overlay
        ..color = Colors.white.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(_GrainPainter o) => o.frame != frame || o.opacity != opacity;
}
