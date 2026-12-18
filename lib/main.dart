import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'look.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const DicaApp());
}

const kOrange = Color(0xFFFF8A2A);
const kBody = Color(0xFF1B1B1D);

class DicaApp extends StatelessWidget {
  const DicaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '디카',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: kBody, colorSchemeSeed: kOrange, useMaterial3: true),
        home: const PickerScreen(),
      );
}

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

class CameraScreen extends StatefulWidget {
  final Dica dica;
  const CameraScreen({super.key, required this.dica});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cams = [];
  CameraController? _ctl;
  int _camIndex = 0;
  bool _flash = true;
  bool _stamp = true;
  late final Dica _dica = widget.dica;
  bool _mono = false;
  bool _busy = false;
  bool _screenFlash = false;
  File? _last;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctl?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _ctl;
    if (state == AppLifecycleState.inactive) {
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
      _camIndex = _cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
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
    if (_cams.length < 2) return;
    HapticFeedback.selectionClick();
    _camIndex = (_camIndex + 1) % _cams.length;
    await _open(_cams[_camIndex]);
  }

  Future<void> _shoot() async {
    final c = _ctl;
    if (c == null || _busy || !c.value.isInitialized || c.value.isTakingPicture) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    try {
      if (_flash && _front) {
        setState(() => _screenFlash = true);
        await Future.delayed(const Duration(milliseconds: 280));
      }
      if (_flash && !_front) await c.setFlashMode(FlashMode.always);
      final shot = await c.takePicture();
      if (_flash && !_front) await c.setFlashMode(FlashMode.off);
      if (_screenFlash) setState(() => _screenFlash = false);
      final bytes = await File(shot.path).readAsBytes();
      final now = DateTime.now();
      final out = await compute(develop, DevelopJob(bytes, _dica.id, _stamp, _flash, _mono, now));
      final dir = await photoDir();
      final name = 'DICA_${now.millisecondsSinceEpoch}.jpg';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(out);
      try { File(shot.path).deleteSync(); } catch (_) {}
      var saved = true;
      try {
        if (!await Gal.hasPermission(toAlbum: true)) await Gal.requestPermission(toAlbum: true);
        await Gal.putImage(file.path, album: '디카');
      } catch (_) {
        saved = false;
      }
      if (!mounted) return;
      setState(() => _last = file);
      if (!saved) _toast('앱 안에는 저장했어요. 갤러리 저장은 권한이 필요해요');
    } catch (e) {
      if (mounted) _toast('못 찍었어요: $e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _screenFlash = false;
        });
      }
    }
  }

  void _toast(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating));

  Future<void> _openGallery() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GalleryScreen()));
    final p = await listPhotos();
    if (mounted) setState(() => _last = p.isEmpty ? null : p.first);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      body: Stack(children: [
        SafeArea(
          child: Column(children: [
            // 위 줄: 플래시 · 날짜 · 색감
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Row(children: [
                _Pill(icon: Icons.photo_camera_rounded, text: _dica.name, on: true, onTap: () => Navigator.of(context).pop()),
                const Spacer(),
                _Pill(icon: _flash ? Icons.flash_on_rounded : Icons.flash_off_rounded, text: _flash ? '플래시' : '끔', on: _flash, onTap: () => setState(() => _flash = !_flash)),
                const SizedBox(width: 8),
                _Pill(icon: Icons.calendar_today_rounded, text: '날짜', on: _stamp, onTap: () => setState(() => _stamp = !_stamp)),
                const SizedBox(width: 8),
                _Pill(icon: Icons.filter_b_and_w_rounded, text: '흑백', on: _mono, onTap: () => setState(() => _mono = !_mono)),
              ]),
            ),
            // 화면 (4:3, 옛 디카 액정처럼)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFD9DADC), Color(0xFF8E9094)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AspectRatio(aspectRatio: 3 / 4, child: _preview(now)),
                    ),
                  ),
                ),
              ),
            ),
            // 아래 줄: 사진첩 · 셔터 · 전환
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 14, 26, 22),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                GestureDetector(
                  onTap: _openGallery,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24, width: 2), color: Colors.white10),
                    clipBehavior: Clip.antiAlias,
                    child: _last == null ? const Icon(Icons.photo_library_outlined, color: Colors.white54) : Image.file(_last!, fit: BoxFit.cover, cacheWidth: 200),
                  ),
                ),
                GestureDetector(
                  onTap: _shoot,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: 82,
                    height: 82,
                    padding: EdgeInsets.all(_busy ? 12 : 6),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                    child: Container(
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFFFB067), kOrange])),
                      child: _busy ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : null,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  iconSize: 28,
                  style: IconButton.styleFrom(fixedSize: const Size(56, 56), backgroundColor: Colors.white10),
                  onPressed: _cams.length < 2 ? null : _switch,
                  icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
                ),
              ]),
            ),
          ]),
        ),
        // 셀카 플래시: 화면을 하얗게
        if (_screenFlash) Positioned.fill(child: Container(color: Colors.white)),
      ]),
    );
  }

  Widget _preview(DateTime now) {
    final c = _ctl;
    if (_error != null) {
      return Container(color: Colors.black, alignment: Alignment.center, padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center));
    }
    if (c == null || !c.value.isInitialized) {
      return Container(color: Colors.black, child: const Center(child: CircularProgressIndicator(color: kOrange)));
    }
    final ps = c.value.previewSize; // 가로 기준
    final w = ps == null ? 3.0 : ps.height;
    final h = ps == null ? 4.0 : ps.width;
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(
        color: Colors.black,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: w,
            height: h,
            child: ColorFiltered(colorFilter: ColorFilter.matrix(_mono ? kMonoMatrix : _dica.previewMatrix), child: CameraPreview(c)),
          ),
        ),
      ),
      if (_stamp)
        Positioned(
          right: 14,
          bottom: 12,
          child: Text(stampText(now),
              style: const TextStyle(
                  color: kOrange,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                  letterSpacing: 1.5,
                  shadows: [Shadow(color: Color(0xAAFF5A00), blurRadius: 6)])),
        ),
      Positioned(
        left: 12,
        top: 10,
        child: Text('${_flash ? '⚡ ' : ''}${_dica.name}${_mono ? ' · 흑백' : ''}', style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

const kMonoMatrix = <double>[
  0.2126 * 1.2, 0.7152 * 1.2, 0.0722 * 1.2, 0, -25.6,
  0.2126 * 1.2, 0.7152 * 1.2, 0.0722 * 1.2, 0, -25.6,
  0.2126 * 1.2, 0.7152 * 1.2, 0.0722 * 1.2, 0, -25.6,
  0, 0, 0, 1, 0,
];

/// 첫 화면: 어떤 디카로 찍을지 고르기.
class PickerScreen extends StatelessWidget {
  const PickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(slivers: [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('어떤 디카로 찍을까요?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('기종마다 색감·밝은 곳 표현·선명도가 달라요', style: TextStyle(color: Colors.white54)),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.74),
              itemCount: dicas.length,
              itemBuilder: (_, i) => _DicaCard(d: dicas[i]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _DicaCard extends StatelessWidget {
  final Dica d;
  const _DicaCard({required this.d});

  @override
  Widget build(BuildContext context) {
    final dark = d.body.computeLuminance() < 0.3;
    return Material(
      color: const Color(0xFF262629),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CameraScreen(dica: d))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // 카메라 그림
            AspectRatio(
              aspectRatio: 1.45,
              child: Container(
                decoration: BoxDecoration(
                  color: d.body,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Stack(children: [
                  Center(
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1C1C1E),
                        border: Border.all(color: dark ? Colors.white24 : Colors.black26, width: 4),
                      ),
                      child: Center(child: Container(width: 16, height: 16, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF4A6A9A)))),
                    ),
                  ),
                  Positioned(right: 10, top: 9, child: Container(width: 20, height: 9, decoration: BoxDecoration(color: dark ? Colors.white30 : Colors.white70, borderRadius: BorderRadius.circular(2)))),
                  Positioned(left: 10, top: 9, child: Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: kOrange))),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            Text(d.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(d.year, style: const TextStyle(fontSize: 11.5, color: kOrange)),
            const SizedBox(height: 6),
            Expanded(child: Text(d.note, style: const TextStyle(fontSize: 12.5, color: Colors.white60, height: 1.35), overflow: TextOverflow.fade)),
          ]),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool on;
  final VoidCallback onTap;
  const _Pill({required this.icon, required this.text, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: on ? const Color(0x33FF8A2A) : Colors.white10,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 18, color: on ? kOrange : Colors.white54),
              const SizedBox(width: 6),
              Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: on ? Colors.white : Colors.white54)),
            ]),
          ),
        ),
      );
}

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
      appBar: AppBar(title: Text(files == null ? '사진' : '사진 ${files.length}장'), backgroundColor: kBody),
      body: files == null
          ? const Center(child: CircularProgressIndicator(color: kOrange))
          : files.isEmpty
              ? const Center(child: Text('아직 찍은 사진이 없어요', style: TextStyle(color: Colors.white54)))
              : GridView.builder(
                  padding: const EdgeInsets.all(2),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2, childAspectRatio: 3 / 4),
                  itemCount: files.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ViewerScreen(files: files, index: i)));
                      _load();
                    },
                    child: Image.file(files[i], fit: BoxFit.cover, cacheWidth: 360),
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
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('${_i + 1} / ${_files.length}'),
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
              try { f.deleteSync(); } catch (_) {}
              if (_files.isEmpty) return Navigator.pop(context);
              setState(() {
                _confirmDelete = false;
                _i = _i.clamp(0, _files.length - 1);
              });
            },
            child: Text(_confirmDelete ? '한 번 더 누르면 지워요' : '지우기', style: const TextStyle(color: Colors.redAccent)),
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
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text('찍은 사진은 휴대폰 갤러리 "디카" 앨범에도 저장돼요. 여기서 지워도 갤러리 사진은 남아요.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12)),
        ),
      ),
    );
  }
}
