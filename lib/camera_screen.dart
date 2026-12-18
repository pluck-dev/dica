import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gallery.dart';
import 'look.dart';
import 'rig.dart';
import 'store.dart';
import 'ui.dart';

enum Flash { off, auto, on }

/// 디카 촬영: 한 장씩. 터치 초점·노출, 길게 눌러 고정, 두 손가락 줌, 위아래로 밝기, 타이머·격자·날짜.
class CameraScreen extends StatefulWidget {
  final Camera cam;
  final Film film;
  const CameraScreen({super.key, required this.cam, required this.film});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  final _rig = Rig();
  late Film _film = widget.film;
  Flash _flash = Flash.off;
  int _timer = 0;
  bool _grid = false;
  bool _stamp = true;
  double _ev = 0; // 사용자가 더한 밝기
  double _zoom = 1, _zoomStart = 1;
  Offset? _focus; // 뷰파인더 안 위치(px)
  bool _locked = false;
  bool _evDrag = false;
  Timer? _focusHide;
  int? _count;
  bool _screenFlash = false, _blink = false;
  int _developing = 0;
  File? _last;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rig.addListener(_onRig);
    _rig.start();
    listPhotos().then((p) {
      if (p.isNotEmpty && mounted) setState(() => _last = p.first);
    });
  }

  void _onRig() {
    if (!mounted) return;
    setState(() {});
    if (_rig.ready) {
      _zoom = 1;
      _rig.setEv(_film.ev + _ev);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusHide?.cancel();
    _rig.removeListener(_onRig);
    _rig.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive && !_busy) {
      _rig.pause();
    } else if (state == AppLifecycleState.resumed && _rig.ctl == null && _rig.cams.isNotEmpty) {
      _rig.open();
    }
  }

  // ---------- 조작 ----------

  Future<void> _tapFocus(Offset local, Size box) async {
    final c = _rig.ctl;
    if (c == null) return;
    tick();
    final p = Viewfinder.toSensor(local, box, c);
    setState(() {
      _focus = local;
      _locked = false;
    });
    try {
      await c.setFocusMode(FocusMode.auto);
      await c.setExposureMode(ExposureMode.auto);
      if (c.value.focusPointSupported) await c.setFocusPoint(p);
      if (c.value.exposurePointSupported) await c.setExposurePoint(p);
    } catch (_) {}
    _hideFocusLater();
  }

  Future<void> _lock(Offset local, Size box) async {
    final c = _rig.ctl;
    if (c == null) return;
    HapticFeedback.heavyImpact();
    await _tapFocus(local, box);
    await Future.delayed(const Duration(milliseconds: 600));
    try {
      await c.setFocusMode(FocusMode.locked);
      await c.setExposureMode(ExposureMode.locked);
    } catch (_) {}
    _focusHide?.cancel();
    if (mounted) setState(() => _locked = true);
  }

  void _hideFocusLater() {
    _focusHide?.cancel();
    _focusHide = Timer(const Duration(seconds: 3), () {
      if (mounted && !_locked && !_evDrag) setState(() => _focus = null);
    });
  }

  Future<void> _resetFocus() async {
    final c = _rig.ctl;
    setState(() {
      _focus = null;
      _locked = false;
    });
    try {
      await c?.setFocusMode(FocusMode.auto);
      await c?.setExposureMode(ExposureMode.auto);
      await c?.setFocusPoint(null);
      await c?.setExposurePoint(null);
    } catch (_) {}
  }

  void _setEv(double v) {
    final lo = _rig.minEv - _film.ev, hi = _rig.maxEv - _film.ev;
    setState(() => _ev = v.clamp(lo < -2 ? -2 : lo, hi > 2 ? 2 : hi));
    _rig.setEv(_film.ev + _ev);
  }

  void _setZoom(double z) {
    final c = _rig.ctl;
    if (c == null) return;
    final v = z.clamp(_rig.minZoom, _rig.maxZoom > 8 ? 8.0 : _rig.maxZoom);
    setState(() => _zoom = v);
    c.setZoomLevel(v).catchError((_) {});
  }

  void _pickFilm(Film f) {
    tick();
    setState(() => _film = f);
    _rig.setEv(f.ev + _ev);
  }

  Future<void> _shoot() async {
    final c = _rig.ctl;
    if (c == null || _busy || !c.value.isInitialized || c.value.isTakingPicture) return;
    setState(() => _busy = true);
    try {
      for (var n = _timer; n >= 1; n--) {
        setState(() => _count = n);
        tick();
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return;
      }
      setState(() => _count = null);
      final useFlash = _flash != Flash.off;
      if (useFlash && _rig.front) {
        setState(() => _screenFlash = true);
        await Future.delayed(const Duration(milliseconds: 260));
      }
      if (!_rig.front) await c.setFlashMode(_flash == Flash.on ? FlashMode.always : (_flash == Flash.auto ? FlashMode.auto : FlashMode.off));
      final raw = await snap(c);
      if (!_rig.front) await c.setFlashMode(FlashMode.off);
      if (!mounted) return;
      setState(() {
        _screenFlash = false;
        _blink = true;
        _developing++;
      });
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 110), () {
        if (mounted) setState(() => _blink = false);
      });
      // 현상은 뒤에서: 그사이 다음 장을 찍을 수 있다.
      final film = _film, stamp = _stamp, flash = _flash == Flash.on, mirror = _rig.front, time = DateTime.now();
      unawaited(() async {
        try {
          final out = await compute(develop, DevelopJob(raw, film.id, stamp, flash, time, mirror: mirror));
          final (file, ok) = await savePhoto(out);
          if (!mounted) return;
          setState(() => _last = file);
          if (!ok) _toast('앱 앨범에 저장했어요. 갤러리 저장은 권한이 필요해요');
        } catch (e) {
          if (mounted) _toast('현상하지 못했어요: $e');
        } finally {
          if (mounted) setState(() => _developing--);
        }
      }());
    } catch (e) {
      if (mounted) _toast('못 찍었어요: $e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _count = null;
          _screenFlash = false;
        });
      }
    }
  }

  void _toast(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t, style: mono(13, color: Colors.white)), behavior: SnackBarBehavior.floating, backgroundColor: kInk));

  // ---------- 화면 ----------

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    return Scaffold(
      body: Stack(children: [
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 12, 4),
              child: Row(children: [
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: kInk)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('> ${cam.code} · ${_film.code} <', style: mono(14, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(_film.name, style: mono(11, color: kMute)),
                  ]),
                ),
                _Tool(
                  icon: _flash == Flash.off ? Icons.flash_off_rounded : (_flash == Flash.auto ? Icons.flash_auto_rounded : Icons.flash_on_rounded),
                  on: _flash != Flash.off,
                  onTap: () => setState(() => _flash = Flash.values[(_flash.index + 1) % 3]),
                ),
                _Tool(icon: Icons.timer_outlined, label: _timer == 0 ? null : '$_timer', on: _timer > 0, onTap: () => setState(() => _timer = _timer == 0 ? 3 : (_timer == 3 ? 10 : 0))),
                _Tool(icon: Icons.grid_3x3_rounded, on: _grid, onTap: () => setState(() => _grid = !_grid)),
                _Tool(icon: Icons.calendar_today_rounded, on: _stamp, onTap: () => setState(() => _stamp = !_stamp)),
              ]),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
                    child: AspectRatio(aspectRatio: 3 / 4, child: LayoutBuilder(builder: (_, bc) => _finder(Size(bc.maxWidth, bc.maxHeight)))),
                  ),
                ),
              ),
            ),
            // 줌·밝기 빠른 버튼
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(children: [
                for (final z in [1.0, 2.0, 3.0])
                  if (z <= _rig.maxZoom)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Pick('${z.toInt()}x', on: (_zoom - z).abs() < 0.05, onTap: () => _setZoom(z)),
                    ),
                const Spacer(),
                Pick('EV ${_ev >= 0 ? '+' : ''}${_ev.toStringAsFixed(1)}', icon: Icons.wb_sunny_outlined, on: _ev != 0, onTap: () => _setEv(0)),
                if (_locked) ...[const SizedBox(width: 6), Pick('고정 풀기', icon: Icons.lock_outline_rounded, on: true, onTap: _resetFocus)],
              ]),
            ),
            // 필름 바꾸기
            SizedBox(
              height: 46,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), children: [
                for (final f in cam.films)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => _pickFilm(f),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                        decoration: BoxDecoration(color: f.id == _film.id ? kInk : Colors.white, border: Border.all(color: f.id == _film.id ? kInk : kLine)),
                        child: Row(children: [
                          Swatch(f, width: 34, height: 22),
                          const SizedBox(width: 6),
                          Text('${f.code} ${f.name}', style: mono(12, color: f.id == _film.id ? Colors.white : kInk, bold: f.id == _film.id)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GalleryScreen())).then((_) async {
                    final p = await listPhotos();
                    if (mounted) setState(() => _last = p.isEmpty ? null : p.first);
                  }),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine, width: 1.5)),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(fit: StackFit.expand, children: [
                      _last == null ? const Icon(Icons.photo_library_outlined, color: kMute) : Image.file(_last!, fit: BoxFit.cover, cacheWidth: 200),
                      if (_developing > 0)
                        Container(color: Colors.black45, alignment: Alignment.center, child: const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))),
                    ]),
                  ),
                ),
                GestureDetector(
                  onTap: _shoot,
                  child: Container(
                    width: 82,
                    height: 82,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: kInk, width: 3)),
                    child: Container(decoration: BoxDecoration(shape: BoxShape.circle, color: _busy ? Colors.black26 : kOrange)),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    tick();
                    setState(() {
                      _focus = null;
                      _locked = false;
                    });
                    _rig.flip();
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine, width: 1.5)),
                    child: const Icon(Icons.cameraswitch_outlined, color: kInk),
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

  Widget _finder(Size box) {
    return GestureDetector(
      onTapUp: (d) => _tapFocus(d.localPosition, box),
      onLongPressStart: (d) => _lock(d.localPosition, box),
      onScaleStart: (d) {
        _zoomStart = _zoom;
        _evDrag = d.pointerCount == 1;
      },
      onScaleUpdate: (d) {
        if (d.pointerCount >= 2) {
          _evDrag = false;
          _setZoom(_zoomStart * d.scale);
        } else if (_evDrag) {
          // 위로 밀면 밝게 (화면 높이의 절반 = 2EV)
          _setEv(_ev - d.focalPointDelta.dy / box.height * 4);
          _focus ??= Offset(box.width / 2, box.height / 2);
        }
      },
      onScaleEnd: (_) {
        _evDrag = false;
        _hideFocusLater();
      },
      child: Stack(fit: StackFit.expand, children: [
        Viewfinder(rig: _rig, film: _film, flash: _flash == Flash.on),
        if (_grid) const IgnorePointer(child: CustomPaint(painter: _GridPainter())),
        if (_stamp)
          Positioned(
            right: 14,
            bottom: 12,
            child: Text(stampText(DateTime.now()),
                style: const TextStyle(color: kOrange, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1.5, shadows: [Shadow(color: Color(0xAAFF5A00), blurRadius: 6)])),
          ),
        if (_focus != null) _focusBox(box),
        if (_zoom > 1.05)
          Positioned(top: 10, left: 0, right: 0, child: Center(child: _badge('${_zoom.toStringAsFixed(1)}x'))),
        if (_locked) Positioned(top: 10, left: 10, child: _badge('AE/AF 고정')),
        if (_count != null)
          Center(child: Text('$_count', style: title(110, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 18, color: Colors.black54)]))),
        if (_blink) Container(color: Colors.white),
      ]),
    );
  }

  Widget _badge(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        color: Colors.black54,
        child: Text(t, style: mono(12, color: kOrange, bold: true)),
      );

  Widget _focusBox(Size box) {
    const s = 74.0;
    final p = _focus!;
    final left = (p.dx - s / 2).clamp(0.0, box.width - s), top = (p.dy - s / 2).clamp(0.0, box.height - s);
    final evY = s / 2 - (_ev / 2) * (s / 2);
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: SizedBox(
          width: s + 34,
          height: s,
          child: Stack(clipBehavior: Clip.none, children: [
            Container(width: s, height: s, decoration: BoxDecoration(border: Border.all(color: _locked ? kOrange : const Color(0xFFFFD54A), width: 1.5))),
            // 밝기 막대 (위아래로 밀어 조절)
            Positioned(left: s + 14, top: 0, child: Container(width: 1.4, height: s, color: const Color(0xFFFFD54A))),
            Positioned(left: s + 5, top: evY - 9, child: const Icon(Icons.wb_sunny_rounded, size: 19, color: Color(0xFFFFD54A))),
          ]),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  final IconData icon;
  final String? label;
  final bool on;
  final VoidCallback onTap;
  const _Tool({required this.icon, required this.on, required this.onTap, this.label});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          tick();
          onTap();
        },
        child: Container(
          width: 40,
          height: 36,
          margin: const EdgeInsets.only(left: 5),
          decoration: BoxDecoration(color: on ? kInk : Colors.white, border: Border.all(color: on ? kInk : kLine)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: on ? Colors.white : kInk),
            if (label != null) Text(label!, style: mono(10, color: on ? Colors.white : kInk, bold: true)),
          ]),
        ),
      );
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      c.drawLine(Offset(s.width * i / 3, 0), Offset(s.width * i / 3, s.height), p);
      c.drawLine(Offset(0, s.height * i / 3), Offset(s.width, s.height * i / 3), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter o) => false;
}
