import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'frame.dart';
import 'look.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const DicaApp());
}

// 키오스크 색
const kPaper = Color(0xFFE9EBEC);
const kInk = Color(0xFF242628);
const kMute = Color(0xFF8C9296);
const kTeal = Color(0xFF1E4552);
const kTealDeep = Color(0xFF0F262E);
const kOrange = Color(0xFFFF8A2A);
const kFont = 'Galmuri';

TextStyle mono(double size, {Color color = kInk, bool bold = false, double spacing = 0.5, double? height}) =>
    TextStyle(fontFamily: kFont, fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, letterSpacing: spacing, height: height);

class DicaApp extends StatelessWidget {
  const DicaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '디카',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          scaffoldBackgroundColor: kPaper,
          colorSchemeSeed: kTeal,
          fontFamily: kFont,
          useMaterial3: true,
          splashFactory: NoSplash.splashFactory,
        ),
        home: const KioskScreen(),
      );
}

// ---------------- 저장소 ----------------

Future<Directory> photoDir() async {
  final d = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
  if (!d.existsSync()) d.createSync(recursive: true);
  return d;
}

Future<List<File>> listPhotos() async {
  final d = await photoDir();
  final files = d.listSync().whereType<File>().where((f) => f.path.endsWith('.jpg')).toList();
  files.sort((a, b) => b.path.compareTo(a.path));
  return files;
}

/// 앱 안에 저장하고 갤러리 "디카" 앨범에도. 갤러리 저장에 실패하면 false.
Future<(File, bool)> savePhoto(Uint8List bytes) async {
  final dir = await photoDir();
  final file = File('${dir.path}/DICA_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await file.writeAsBytes(bytes);
  try {
    if (!await Gal.hasPermission(toAlbum: true)) await Gal.requestPermission(toAlbum: true);
    await Gal.putImage(file.path, album: '디카');
    return (file, true);
  } catch (_) {
    return (file, false);
  }
}

// ---------------- 공통 조각 ----------------

/// > TEXT < 버튼
class BracketButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool dark;
  final double size;
  const BracketButton(this.text, {super.key, this.onTap, this.dark = false, this.size = 18});

  @override
  Widget build(BuildContext context) {
    final fg = dark ? kTealDeep : kInk;
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: size * 0.9, vertical: size * 0.45),
          decoration: BoxDecoration(color: dark ? const Color(0xFFF1F3F3) : Colors.white, border: Border.all(color: fg.withValues(alpha: 0.25))),
          child: Text('>  $text  <', style: mono(size, color: fg, bold: true, spacing: 1.5)),
        ),
      ),
    );
  }
}

/// 위쪽 단계 줄: CAMERA · FILM · FRAME · SHOOT · FINISH
class StepBar extends StatelessWidget {
  final int current;
  final bool dark;
  const StepBar({super.key, required this.current, this.dark = false});

  static const steps = [
    ('CAMERA', Icons.photo_camera_outlined),
    ('FILM', Icons.camera_roll_outlined),
    ('FRAME', Icons.grid_view_rounded),
    ('SHOOT', Icons.center_focus_strong_outlined),
    ('FINISH', Icons.auto_awesome_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final on = dark ? Colors.white : kInk;
    final off = dark ? Colors.white30 : const Color(0xFFB2B7BA);
    return Row(children: [
      for (var i = 0; i < steps.length; i++) ...[
        if (i > 0) Expanded(child: Container(height: 1, margin: const EdgeInsets.only(bottom: 16), color: off.withValues(alpha: 0.6))),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 34,
            height: 34,
            decoration: i == current ? BoxDecoration(border: Border.all(color: on, width: 1.4)) : null,
            child: Icon(steps[i].$2, size: 19, color: i == current ? on : off),
          ),
          const SizedBox(height: 4),
          Text(steps[i].$1, style: mono(9.5, color: i == current ? on : off, bold: i == current, spacing: 1)),
        ]),
      ],
    ]);
  }
}

/// 디카 그림 (실제 제품 사진 대신 그린 것).
class CameraArt extends StatelessWidget {
  final Camera cam;
  final double width;
  const CameraArt({super.key, required this.cam, this.width = 130});

  @override
  Widget build(BuildContext context) => SizedBox(width: width, height: width * 0.68, child: CustomPaint(painter: _CamPainter(cam)));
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
    // 그림자
    c.drawOval(Rect.fromLTWH(w * 0.08, h * 0.88, w * 0.84, h * 0.1), Paint()..color = Colors.black.withValues(alpha: 0.12)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    Rect r;
    switch (cam.body) {
      case Body.slim:
        r = Rect.fromLTWH(w * 0.06, h * 0.2, w * 0.88, h * 0.62);
      case Body.compact:
        r = Rect.fromLTWH(w * 0.08, h * 0.14, w * 0.84, h * 0.7);
      case Body.bridge:
        r = Rect.fromLTWH(w * 0.12, h * 0.16, w * 0.82, h * 0.68);
    }
    // 위 버튼
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.right - w * 0.24, r.top - h * 0.06, w * 0.13, h * 0.08), const Radius.circular(3)), body);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(cam.body == Body.slim ? 6 : 10));
    c.drawRRect(rr, body);
    c.drawRRect(rr, edge);
    if (cam.body == Body.bridge) {
      final grip = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.04, h * 0.14, w * 0.2, h * 0.72), const Radius.circular(12));
      c.drawRRect(grip, Paint()..color = const Color(0xFF1D1D1F));
    }
    // 플래시
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + r.width * 0.1, r.top + r.height * 0.1, r.width * 0.2, r.height * 0.14), const Radius.circular(2)),
        Paint()..color = const Color(0xFFF4F4F0));
    c.drawCircle(Offset(r.left + r.width * 0.38, r.top + r.height * 0.17), r.height * 0.045, Paint()..color = const Color(0xFFE2463B));
    // 렌즈
    final lc = Offset(cam.body == Body.slim ? r.right - r.width * 0.28 : r.center.dx + r.width * 0.08, r.center.dy + r.height * 0.06);
    final lr = r.height * (cam.body == Body.bridge ? 0.42 : 0.36);
    c.drawCircle(lc, lr, Paint()..color = dark ? const Color(0xFF5A5A5E) : const Color(0xFFB9BCC0));
    c.drawCircle(lc, lr, edge);
    c.drawCircle(lc, lr * 0.8, Paint()..color = const Color(0xFF2A2A2D));
    c.drawCircle(lc, lr * 0.55, Paint()..shader = const RadialGradient(colors: [Color(0xFF4F6E9A), Color(0xFF101418)]).createShader(Rect.fromCircle(center: lc, radius: lr * 0.55)));
    c.drawCircle(lc.translate(-lr * 0.18, -lr * 0.2), lr * 0.12, Paint()..color = Colors.white.withValues(alpha: 0.7));
    // 이름 글자 띠
    c.drawRect(Rect.fromLTWH(r.left + r.width * 0.08, r.bottom - r.height * 0.16, r.width * 0.22, r.height * 0.04), Paint()..color = dark ? Colors.white38 : Colors.black26);
  }

  @override
  bool shouldRepaint(_CamPainter o) => o.cam != cam;
}

// ---------------- 키오스크: 카메라 → 필름 → 프레임 ----------------

class KioskScreen extends StatefulWidget {
  const KioskScreen({super.key});

  @override
  State<KioskScreen> createState() => _KioskScreenState();
}

class _KioskScreenState extends State<KioskScreen> {
  Camera? _cam;
  Film? _film;
  Layout _layout = layouts[1];
  FrameColor _color = frameColors.first;

  int get _step => _film == null ? 0 : 2;

  Future<void> _pickCamera(Camera cam) async {
    final film = await showModalBottomSheet<Film>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilmSheet(cam: cam),
    );
    if (film == null || !mounted) return;
    setState(() {
      _cam = cam;
      _film = film;
    });
  }

  void _start() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ShootScreen(cam: _cam!, film: _film!, layout: _layout, color: _color),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _film == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _film = null);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 0),
              child: Row(children: [
                Text('D I C A', style: mono(20, bold: true, spacing: 3).copyWith(fontFamily: 'Galmuri14')),
                const Spacer(),
                IconButton(
                  tooltip: '앨범',
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GalleryScreen())),
                  icon: const Icon(Icons.photo_library_outlined, color: kInk),
                ),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 6), child: StepBar(current: _step)),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _film == null ? _cameraStep() : _frameStep(),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _cameraStep() {
    return ListView(
      key: const ValueKey('camera'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        Text('카메라를 골라 주세요', style: mono(15, color: kMute)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 22,
          children: [
            for (var i = 0; i < cameras.length; i++)
              Padding(
                // 키오스크처럼 살짝 엇갈리게
                padding: EdgeInsets.only(top: i.isOdd ? 26 : 0),
                child: _CameraTile(cam: cameras[i], onTap: () => _pickCamera(cameras[i])),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text('* 기종 색감은 리뷰·기사에 나온 경향을 옮긴 거예요. 실제 카메라와 똑같지는 않아요.', style: mono(10.5, color: kMute, height: 1.5)),
      ],
    );
  }

  Widget _frameStep() {
    final cam = _cam!, film = _film!;
    return Column(key: const ValueKey('frame'), children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 16), children: [
          Row(children: [
            CameraArt(cam: cam, width: 70),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('> ${cam.code} · FILM ${film.code} <', style: mono(15, bold: true)),
                const SizedBox(height: 3),
                Text(film.name, style: mono(13, color: kMute)),
              ]),
            ),
            TextButton(onPressed: () => setState(() => _film = null), child: Text('바꾸기', style: mono(13, color: kTeal))),
          ]),
          const SizedBox(height: 22),
          Text('FRAME', style: mono(13, color: kMute, spacing: 2)),
          const SizedBox(height: 10),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: layouts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, i) {
                final l = layouts[i];
                final sel = l.id == _layout.id;
                return GestureDetector(
                  onTap: () => setState(() => _layout = l),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    decoration: BoxDecoration(color: sel ? Colors.white : Colors.white54, border: Border.all(color: sel ? kInk : Colors.transparent, width: 1.4)),
                    child: Column(children: [
                      Expanded(child: Center(child: LayoutThumb(layout: l, color: _color, height: 128))),
                      const SizedBox(height: 8),
                      Text(l.code, style: mono(12, bold: sel)),
                      Text(l.name, style: mono(10, color: kMute)),
                    ]),
                  ),
                );
              },
            ),
          ),
          if (!_layout.single) ...[
            const SizedBox(height: 22),
            Text('COLOR', style: mono(13, color: kMute, spacing: 2)),
            const SizedBox(height: 10),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final c in frameColors)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.bg,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.name == _color.name ? kInk : Colors.black12, width: c.name == _color.name ? 2.4 : 1),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(c.name, style: mono(10, color: c.name == _color.name ? kInk : kMute)),
                  ]),
                ),
            ]),
          ],
          const SizedBox(height: 18),
          Text(
            _layout.single ? '한 번 누를 때마다 한 장씩 찍어요.' : '시작하면 3초마다 한 장씩 ${_layout.cuts}장을 연달아 찍고 프레임으로 만들어 드려요.',
            style: mono(11.5, color: kMute, height: 1.5),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Row(children: [
          GestureDetector(onTap: () => setState(() => _film = null), child: Text('◀ BACK', style: mono(14))),
          const Spacer(),
          BracketButton('START!', onTap: _start, size: 20),
        ]),
      ),
    ]);
  }
}

class _CameraTile extends StatelessWidget {
  final Camera cam;
  final VoidCallback onTap;
  const _CameraTile({required this.cam, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.sizeOf(context).width - 32 - 12) / 2;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: w,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('>  ${cam.code}  <', style: mono(17, bold: true, spacing: 1.2)),
          const SizedBox(height: 10),
          Center(child: CameraArt(cam: cam, width: w * 0.86)),
          const SizedBox(height: 10),
          Text(cam.tagEn, style: mono(11.5, color: const Color(0xFF55595C), height: 1.45, spacing: 1)),
          const SizedBox(height: 2),
          Text('${cam.films.length} FILMS', style: mono(11.5, color: const Color(0xFF55595C), spacing: 1)),
        ]),
      ),
    );
  }
}

/// 카메라를 누르면 뜨는 어두운 청록 상세: 설명 + 필름 고르기.
class FilmSheet extends StatefulWidget {
  final Camera cam;
  const FilmSheet({super.key, required this.cam});

  @override
  State<FilmSheet> createState() => _FilmSheetState();
}

class _FilmSheetState extends State<FilmSheet> {
  late Film _film = widget.cam.films.first;

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kTeal, kTealDeep]),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: StepBar(current: 1, dark: true)),
              const SizedBox(width: 8),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26)),
            ]),
            const SizedBox(height: 16),
            Text('> ${cam.code} : ${cam.tagEn.replaceAll('\n', ' AND ')} <', style: mono(14, color: Colors.white, height: 1.5)),
            const SizedBox(height: 4),
            Text('> ${cam.desc} <', style: mono(13, color: Colors.white, height: 1.5)),
            const SizedBox(height: 4),
            Text('> REF : ${cam.model} <', style: mono(11, color: Colors.white54, height: 1.5)),
            const SizedBox(height: 18),
            Center(child: CameraArt(cam: cam, width: 150)),
            const SizedBox(height: 18),
            for (final f in cam.films)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _film = f);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: f.id == _film.id ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.04),
                    border: Border.all(color: f.id == _film.id ? Colors.white : Colors.white24, width: f.id == _film.id ? 1.4 : 1),
                  ),
                  child: Row(children: [
                    // 필름 색 견본 (필름 조각처럼)
                    Container(
                      width: 66,
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
                      color: const Color(0xFF111111),
                      child: Row(children: [for (final c in f.swatch) Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 1), color: c))]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('FILM ${f.code} · ${f.name}', style: mono(14, color: Colors.white, bold: true)),
                        const SizedBox(height: 3),
                        Text(f.mood, style: mono(11.5, color: Colors.white70)),
                      ]),
                    ),
                    if (f.id == _film.id) const Icon(Icons.check_rounded, color: Colors.white),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            Center(child: BracketButton('NEXT', dark: true, onTap: () => Navigator.pop(context, _film))),
          ]),
        ),
      ),
    );
  }
}

// ---------------- 촬영 ----------------

class ShootScreen extends StatefulWidget {
  final Camera cam;
  final Film film;
  final Layout layout;
  final FrameColor color;
  const ShootScreen({super.key, required this.cam, required this.film, required this.layout, required this.color});

  @override
  State<ShootScreen> createState() => _ShootScreenState();
}

class _ShootScreenState extends State<ShootScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cams = [];
  CameraController? _ctl;
  int _camIndex = 0;
  bool _flash = false;
  bool _stamp = true;
  bool _running = false;
  bool _screenFlash = false;
  bool _blink = false;
  int? _count; // 카운트다운 숫자
  int _taken = 0;
  File? _last;
  String? _error;
  bool _closed = false;

  Layout get _l => widget.layout;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    _closed = true;
    WidgetsBinding.instance.removeObserver(this);
    _ctl?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _ctl;
    if (state == AppLifecycleState.inactive && !_running) {
      _ctl = null;
      if (mounted) setState(() {});
      c?.dispose();
    } else if (state == AppLifecycleState.resumed && c == null && _cams.isNotEmpty) {
      _open(_cams[_camIndex]);
    }
  }

  Future<void> _init() async {
    try {
      _cams = await availableCameras();
      if (_cams.isEmpty) {
        setState(() => _error = '카메라를 찾지 못했어요');
        return;
      }
      // 여러 컷이면 보통 같이 찍으니 셀카 쪽부터
      final want = _l.single ? CameraLensDirection.back : CameraLensDirection.front;
      _camIndex = _cams.indexWhere((c) => c.lensDirection == want);
      if (_camIndex < 0) _camIndex = 0;
      await _open(_cams[_camIndex]);
      final p = await listPhotos();
      if (p.isNotEmpty && mounted) setState(() => _last = p.first);
    } catch (e) {
      if (mounted) setState(() => _error = '카메라를 열지 못했어요\n$e');
    }
  }

  Future<void> _open(CameraDescription cam) async {
    final old = _ctl;
    _ctl = null;
    if (mounted) setState(() {});
    await old?.dispose();
    final c = CameraController(cam, ResolutionPreset.veryHigh, enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
    try {
      await c.initialize();
      await c.setFlashMode(FlashMode.off);
      if (!mounted) return c.dispose();
      setState(() {
        _ctl = c;
        _error = null;
      });
    } on CameraException catch (e) {
      setState(() => _error = e.code == 'CameraAccessDenied' ? '설정에서 카메라 권한을 허용해 주세요' : '카메라 오류: ${e.description}');
    }
  }

  bool get _front => _cams.isNotEmpty && _cams[_camIndex].lensDirection == CameraLensDirection.front;

  Future<void> _switch() async {
    if (_cams.length < 2 || _running) return;
    HapticFeedback.selectionClick();
    _camIndex = (_camIndex + 1) % _cams.length;
    await _open(_cams[_camIndex]);
  }

  /// 한 장 찍어서 원본 바이트를 돌려준다. 현상은 부른 쪽이 백그라운드로 돌린다.
  Future<Uint8List> _snap() async {
    final c = _ctl!;
    if (_flash && _front) {
      setState(() => _screenFlash = true);
      await Future.delayed(const Duration(milliseconds: 260));
    }
    if (_flash && !_front) await c.setFlashMode(FlashMode.always);
    final shot = await c.takePicture();
    if (_flash && !_front) await c.setFlashMode(FlashMode.off);
    if (mounted) {
      setState(() {
        _screenFlash = false;
        _blink = true;
      });
    }
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) setState(() => _blink = false);
    });
    HapticFeedback.mediumImpact();
    final bytes = await File(shot.path).readAsBytes();
    try {
      File(shot.path).deleteSync();
    } catch (_) {}
    return bytes;
  }

  Future<void> _shoot() async {
    final c = _ctl;
    if (c == null || _running || !c.value.isInitialized || c.value.isTakingPicture) return;
    setState(() {
      _running = true;
      _taken = 0;
    });
    try {
      if (_l.single) {
        final raw = await _snap();
        final out = await compute(develop, DevelopJob(raw, widget.film.id, _stamp, _flash, DateTime.now()));
        final (file, ok) = await savePhoto(out);
        if (!mounted) return;
        setState(() => _last = file);
        if (!ok) _toast('앱 안에는 저장했어요. 갤러리 저장은 권한이 필요해요');
      } else {
        final jobs = <Future<Uint8List>>[];
        for (var i = 0; i < _l.cuts; i++) {
          for (var n = 3; n >= 1; n--) {
            if (_closed) return;
            setState(() => _count = n);
            HapticFeedback.selectionClick();
            await Future.delayed(const Duration(milliseconds: 900));
          }
          if (_closed) return;
          setState(() => _count = null);
          final raw = await _snap();
          jobs.add(compute(develop, DevelopJob(raw, widget.film.id, false, _flash, DateTime.now())));
          setState(() => _taken = i + 1);
          await Future.delayed(const Duration(milliseconds: 350));
        }
        setState(() => _count = 0); // 만드는 중
        final shots = await Future.wait(jobs);
        final framed = await compose(shots, _l, widget.color, cam: widget.cam, film: widget.film, time: DateTime.now());
        final (file, ok) = await savePhoto(framed);
        if (!mounted) return;
        setState(() {
          _last = file;
          _count = null;
        });
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(file: file, savedToGallery: ok)));
      }
    } catch (e) {
      if (mounted) _toast('못 찍었어요: $e');
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          _screenFlash = false;
          _count = null;
          _taken = 0;
        });
      }
    }
  }

  void _toast(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t, style: mono(13, color: Colors.white)), behavior: SnackBarBehavior.floating));

  @override
  Widget build(BuildContext context) {
    final film = widget.film;
    return Scaffold(
      backgroundColor: kTealDeep,
      body: Stack(children: [
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: const StepBar(current: 3, dark: true),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 12, 4),
              child: Row(children: [
                IconButton(onPressed: _running ? null : () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20)),
                Expanded(
                  child: Text('> ${widget.cam.code} · FILM ${film.code} · ${_l.code} <',
                      style: mono(13, color: Colors.white, bold: true), overflow: TextOverflow.ellipsis),
                ),
                _Toggle(icon: _flash ? Icons.flash_on_rounded : Icons.flash_off_rounded, on: _flash, onTap: () => setState(() => _flash = !_flash)),
                if (_l.single) ...[
                  const SizedBox(width: 6),
                  _Toggle(icon: Icons.calendar_today_rounded, on: _stamp, onTap: () => setState(() => _stamp = !_stamp)),
                ],
              ]),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(border: Border.all(color: Colors.white24)),
                    child: AspectRatio(aspectRatio: 3 / 4, child: _preview()),
                  ),
                ),
              ),
            ),
            if (!_l.single)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < _l.cuts; i++)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(color: i < _taken ? kOrange : Colors.transparent, border: Border.all(color: Colors.white54)),
                    ),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 14, 26, 20),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                GestureDetector(
                  onTap: _running ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GalleryScreen())).then((_) async {
                        final p = await listPhotos();
                        if (mounted) setState(() => _last = p.isEmpty ? null : p.first);
                      }),
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(border: Border.all(color: Colors.white38, width: 1.5), color: Colors.white10),
                    clipBehavior: Clip.antiAlias,
                    child: _last == null ? const Icon(Icons.photo_library_outlined, color: Colors.white54) : Image.file(_last!, fit: BoxFit.cover, cacheWidth: 200),
                  ),
                ),
                GestureDetector(
                  onTap: _shoot,
                  child: Container(
                    width: 84,
                    height: 84,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                    child: Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, color: _running ? Colors.white24 : kOrange),
                      alignment: Alignment.center,
                      child: _running
                          ? const SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : (_l.single ? null : Text('START', style: mono(12, color: Colors.white, bold: true))),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _cams.length < 2 ? null : _switch,
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(border: Border.all(color: Colors.white38, width: 1.5), color: Colors.white10),
                    child: const Icon(Icons.cameraswitch_outlined, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ]),
        ),
        if (_screenFlash) Positioned.fill(child: Container(color: Colors.white)),
      ]),
    );
  }

  Widget _preview() {
    final c = _ctl;
    if (_error != null) {
      return Container(color: Colors.black, alignment: Alignment.center, padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center, style: mono(13, color: Colors.white)));
    }
    if (c == null || !c.value.isInitialized) {
      return Container(color: Colors.black, child: const Center(child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2)));
    }
    final ps = c.value.previewSize;
    final w = ps == null ? 3.0 : ps.height;
    final h = ps == null ? 4.0 : ps.width;
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(
        color: Colors.black,
        child: ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(width: w, height: h, child: ColorFiltered(colorFilter: ColorFilter.matrix(widget.film.previewMatrix), child: CameraPreview(c))),
          ),
        ),
      ),
      // 뷰파인더 모서리
      const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _CornerPainter()))),
      if (_l.single && _stamp)
        Positioned(
          right: 14,
          bottom: 12,
          child: Text(stampText(DateTime.now()),
              style: const TextStyle(color: kOrange, fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: 1.5, shadows: [Shadow(color: Color(0xAAFF5A00), blurRadius: 6)])),
        ),
      Positioned(left: 12, top: 10, child: Text('${_flash ? '⚡ ' : ''}${widget.film.name}', style: mono(12, color: Colors.white70))),
      if (_count != null)
        Container(
          color: Colors.black26,
          alignment: Alignment.center,
          child: _count == 0
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 14),
                  Text('> 프레임 만드는 중 <', style: mono(15, color: Colors.white)),
                ])
              : Text('$_count', style: mono(110, color: Colors.white, bold: true).copyWith(fontFamily: 'Galmuri14', shadows: const [Shadow(blurRadius: 18, color: Colors.black54)])),
        ),
      if (_blink) Container(color: Colors.white),
    ]);
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter();

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Colors.white70
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    const m = 14.0, l = 22.0;
    for (final (x, y, dx, dy) in [(m, m, 1.0, 1.0), (s.width - m, m, -1.0, 1.0), (m, s.height - m, 1.0, -1.0), (s.width - m, s.height - m, -1.0, -1.0)]) {
      c.drawLine(Offset(x, y), Offset(x + l * dx, y), p);
      c.drawLine(Offset(x, y), Offset(x, y + l * dy), p);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter o) => false;
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final bool on;
  final VoidCallback onTap;
  const _Toggle({required this.icon, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          width: 40,
          height: 36,
          decoration: BoxDecoration(color: on ? kOrange.withValues(alpha: 0.25) : Colors.white10, border: Border.all(color: on ? kOrange : Colors.white24)),
          child: Icon(icon, size: 19, color: on ? kOrange : Colors.white60),
        ),
      );
}

// ---------------- 완성 ----------------

class ResultScreen extends StatelessWidget {
  final File file;
  final bool savedToGallery;
  const ResultScreen({super.key, required this.file, required this.savedToGallery});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPaper,
      body: SafeArea(
        child: Column(children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 0), child: StepBar(current: 4)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Center(
                child: DecoratedBox(
                  decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 22, offset: Offset(0, 10))]),
                  child: Image.file(file),
                ),
              ),
            ),
          ),
          Text(savedToGallery ? '갤러리 "디카" 앨범에 저장했어요' : '앱 앨범에 저장했어요 (갤러리 권한이 없어요)', style: mono(12, color: kMute)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              BracketButton('보내기', size: 15, onTap: () => SharePlus.instance.share(ShareParams(files: [XFile(file.path)]))),
              BracketButton('다시 찍기', size: 15, onTap: () => Navigator.pop(context)),
              BracketButton('처음으로', size: 15, onTap: () => Navigator.of(context).popUntil((r) => r.isFirst)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------------- 앨범 ----------------

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<File>? _files;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final f = await listPhotos();
    if (mounted) setState(() => _files = f);
  }

  @override
  Widget build(BuildContext context) {
    final files = _files;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPaper,
        surfaceTintColor: Colors.transparent,
        title: Text(files == null ? 'ALBUM' : 'ALBUM · ${files.length}', style: mono(17, bold: true, spacing: 2)),
      ),
      body: files == null
          ? const Center(child: CircularProgressIndicator(color: kTeal))
          : files.isEmpty
              ? Center(child: Text('> 아직 찍은 사진이 없어요 <', style: mono(14, color: kMute)))
              : GridView.builder(
                  padding: const EdgeInsets.all(10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 3 / 4),
                  itemCount: files.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ViewerScreen(files: files, index: i)));
                      _load();
                    },
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(4),
                      child: Image.file(files[i], fit: BoxFit.cover, cacheWidth: 360),
                    ),
                  ),
                ),
    );
  }
}

class ViewerScreen extends StatefulWidget {
  final List<File> files;
  final int index;
  const ViewerScreen({super.key, required this.files, required this.index});

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late final List<File> _files = [...widget.files];
  late final PageController _pc = PageController(initialPage: widget.index);
  late int _i = widget.index;
  bool _confirmDelete = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kTealDeep,
      appBar: AppBar(
        backgroundColor: kTealDeep,
        foregroundColor: Colors.white,
        title: Text('${_i + 1} / ${_files.length}', style: mono(16, color: Colors.white)),
        actions: [
          IconButton(
            tooltip: '보내기',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(_files[_i].path)])),
          ),
          TextButton(
            onPressed: () {
              if (!_confirmDelete) return setState(() => _confirmDelete = true);
              final f = _files.removeAt(_i);
              try {
                f.deleteSync();
              } catch (_) {}
              if (_files.isEmpty) return Navigator.pop(context);
              setState(() {
                _confirmDelete = false;
                _i = _i.clamp(0, _files.length - 1);
              });
            },
            child: Text(_confirmDelete ? '한 번 더 누르면 지워요' : '지우기', style: mono(13, color: const Color(0xFFFF8080))),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pc,
        itemCount: _files.length,
        onPageChanged: (i) => setState(() {
          _i = i;
          _confirmDelete = false;
        }),
        itemBuilder: (_, i) => InteractiveViewer(child: Center(child: Image.file(_files[i]))),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text('갤러리 "디카" 앨범에도 저장돼요. 여기서 지워도 갤러리 사진은 남아요.', textAlign: TextAlign.center, style: mono(11, color: Colors.white38)),
        ),
      ),
    );
  }
}
