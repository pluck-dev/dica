import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'beauty.dart';
import 'facefx.dart';
import 'gallery.dart';
import 'look.dart';
import 'rig.dart';
import 'store.dart';
import 'ui.dart';
import 'video.dart';

enum Flash { off, auto, on }

/// 디카 촬영: 한 장씩. 터치 초점·노출, 길게 눌러 고정, 두 손가락 줌, 위아래로 밝기, 타이머·격자·날짜.
class CameraScreen extends StatefulWidget {
  final Camera cam;
  final Film film;

  /// 얼굴 필터 모드: 앞 카메라, 초록 마녀(손 포털) 켜짐.
  final bool face;
  const CameraScreen({super.key, required this.cam, required this.film, this.face = false});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  final _rig = Rig(audio: true);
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
  // 동영상
  bool _video = false, _recording = false, _stopping = false;
  DateTime? _recStart;
  Timer? _recTick;
  // 화면 비율: 0 전체 화면, 1 3:4, 2 1:1
  int _ratio = 0;
  double _fullAspect = 9 / 19.5;
  double? _pendingZoom;
  // 얼굴 보정
  BeautyLevel _beauty = const BeautyLevel(0, 0);
  late bool _beautyPanel = widget.face;
  Warp? _liveWarp; // 바로 세운 카메라 영상 기준
  bool _streaming = false, _detecting = false;
  int _miss = 0;
  DateTime _lastDetect = DateTime(2000);
  // 얼굴 필터
  late final bool _fx = widget.face; // 얼굴 필터 모드: 메시·손 추적
  int _char = 0, _before = 0; // 0 = 원본, 1.. = fxChars
  FaceShape? _shape; // 바로 세운 영상 기준
  List<Offset> _hands = const [];
  final _swipe = Swipe();
  String? _charKey(int i) => i == 0 ? null : fxChars[i - 1].$1;
  double get _aspect => _ratio == 0 ? _fullAspect : (_ratio == 1 ? 3 / 4 : 1.0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rig.addListener(_onRig);
    _rig.start(preferFront: widget.face);
    loadBeautyShader();
    if (widget.face) {
      loadFx().then((_) {
        if (mounted) setState(() {});
      });
    }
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
      final z = _pendingZoom;
      if (z != null) {
        _pendingZoom = null;
        _setZoom(z);
      }
      if (_rig.ctl != null && !_rig.ctl!.value.isStreamingImages) _streaming = false;
      _syncStream();
    } else {
      _streaming = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusHide?.cancel();
    _recTick?.cancel();
    _rig.removeListener(_onRig);
    _rig.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive && !_busy && !_recording) {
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

  /// 줌 버튼: 1보다 작으면 초광각(카메라 자체 0.5배 또는 초광각 렌즈로 바꾸기).
  void _zoomTo(double z) {
    tick();
    if (z < 1) {
      if (_rig.minZoom < 0.95 && !_rig.onWide) return _setZoom(_rig.minZoom);
      if (_rig.wide >= 0) _rig.use(_rig.wide);
      return;
    }
    if (_rig.onWide) {
      _pendingZoom = z;
      _rig.use(_rig.main);
      return;
    }
    _setZoom(z);
  }

  bool get _hasWide => !_rig.front && (_rig.minZoom < 0.95 || _rig.wide >= 0);
  double get _wideLabel => _rig.minZoom < 0.95 && !_rig.onWide ? _rig.minZoom : 0.5;
  bool get _wideOn => _rig.onWide || (_rig.minZoom < 0.95 && (_zoom - _rig.minZoom).abs() < 0.05);

  Future<void> _toggleRec() async {
    final c = _rig.ctl;
    if (c == null || !c.value.isInitialized) return;
    if (!_recording) {
      if (_busy) return;
      _recording = true; // 흐름부터 멈춘다(녹화와 동시에 못 돌 수 있음)
      await _syncStream();
      _recording = false;
      try {
        await c.prepareForVideoRecording();
        if (!_rig.front && _flash != Flash.off) await c.setFlashMode(FlashMode.torch);
        await c.startVideoRecording();
      } catch (e) {
        _toast('녹화를 시작하지 못했어요: $e');
        _syncStream();
        return;
      }
      HapticFeedback.mediumImpact();
      setState(() {
        _recording = true;
        _recStart = DateTime.now();
      });
      _recTick = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!mounted) return;
        setState(() {});
        if (DateTime.now().difference(_recStart!).inSeconds >= 60) _toggleRec();
      });
      return;
    }
    if (_stopping) return;
    _stopping = true;
    _recTick?.cancel();
    final film = _film, stamp = _stamp, mirror = _rig.front, aspect = _aspect, time = _recStart ?? DateTime.now();
    setState(() {
      _recording = false;
      _developing++;
    });
    try {
      final x = await c.stopVideoRecording();
      if (!_rig.front) await c.setFlashMode(FlashMode.off);
      HapticFeedback.mediumImpact();
      unawaited(() async {
        try {
          final r = await developVideo(x.path, film, stamp: stamp, mirror: mirror, aspect: aspect, time: time);
          if (mounted) {
            _toast(switch (r) {
              VideoResult.film => '동영상을 갤러리 "디카" 앨범에 저장했어요',
              VideoResult.raw => '필름 색을 못 입혀 원본으로 저장했어요',
              VideoResult.failed => '동영상을 저장하지 못했어요. 갤러리 권한을 확인해 주세요',
            });
          }
        } finally {
          if (mounted) setState(() => _developing--);
        }
      }());
    } catch (e) {
      if (mounted) {
        setState(() => _developing--);
        _toast('녹화를 마치지 못했어요: $e');
      }
    } finally {
      _stopping = false;
      _syncStream();
    }
  }

  String get _recText {
    final d = _recStart == null ? Duration.zero : DateTime.now().difference(_recStart!);
    return '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  // ---------- 얼굴 보정 ----------

  Future<void> _syncStream() async {
    final c = _rig.ctl;
    if (c == null || !c.value.isInitialized) return;
    final want = (_beauty.on || _fx) && !_recording;
    if (want && !_streaming) {
      _streaming = true;
      try {
        await c.startImageStream(_onFrame);
      } catch (e) {
        _streaming = false;
        debugPrint('영상 흐름 시작 실패: $e');
      }
    } else if (!want && _streaming) {
      _streaming = false;
      try {
        await c.stopImageStream();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _liveWarp = null;
          _shape = null;
          _hands = const [];
        });
      }
    }
  }

  void _onFrame(CameraImage im) {
    final desc = _rig.desc;
    if (_detecting || desc == null || DateTime.now().difference(_lastDetect).inMilliseconds < 80) return;
    _detecting = true;
    _lastDetect = DateTime.now();
    analyzeFrame(im, desc, _beauty, fx: _fx).then((r) {
      _detecting = false;
      if (!mounted || !_streaming) return;
      setState(() {
        final w = r?.warp, s = r?.shape;
        if (w == null && s == null) {
          if (++_miss >= 3) {
            _liveWarp = null;
            _shape = null;
          }
        } else {
          _miss = 0;
          _liveWarp = w == null ? null : (_liveWarp == null ? w : _liveWarp!.lerpTo(w, 0.6));
          _shape = s == null ? null : (_shape == null ? s : _shape!.lerpTo(s, 0.7));
        }
        _hands = r?.hands ?? const [];
        if (_fx && _swipe.update(_hands, r?.shape, DateTime.now())) {
          // 손이 얼굴을 덮은 순간 다음 캐릭터로 (원본 → 마녀 → 광대 → 해골 → 사이보그 → 원본)
          _before = _char;
          _char = (_char + 1) % (fxChars.length + 1);
          HapticFeedback.heavyImpact();
        }
      });
    });
  }

  void _setBeauty(BeautyLevel b) {
    tick();
    setState(() {
      _beauty = b;
      if (!b.on) _liveWarp = null;
    });
    _syncStream();
  }

  /// 바로 세운 영상 정규화 → 뷰파인더 상자 정규화(앞 카메라는 좌우 뒤집기), 길이 배율.
  (Offset Function(double, double), double)? _mapper(Size box) {
    final c = _rig.ctl;
    if (c == null) return null;
    final ps = c.value.previewSize;
    final pw = ps == null ? 3.0 : ps.height, ph = ps == null ? 4.0 : ps.width;
    final s = (box.width / pw) > (box.height / ph) ? box.width / pw : box.height / ph;
    final dw = pw * s, dh = ph * s;
    final front = _rig.front;
    return ((x, y) => Offset(((front ? 1 - x : x) * dw - (dw - box.width) / 2) / box.width, (y * dh - (dh - box.height) / 2) / box.height), dw / box.width);
  }

  Warp? _boxWarp(Size box) {
    final w = _liveWarp, m = _mapper(box);
    if (w == null || m == null || !_beauty.on) return null;
    return w.mapTo(m.$1, m.$2);
  }

  Widget _witchLayer(Size box) {
    final m = _mapper(box);
    if (!_fx || m == null) return const SizedBox.shrink();
    final e = _swipe.edge;
    final y = _swipe.face?.center.dy ?? 0.5;
    double? edge;
    var dir = 1;
    var gap = 0.0;
    if (e != null) {
      final a = m.$1(e, y).dx, b = m.$1(e + _swipe.dir * 0.01, y).dx;
      edge = a;
      dir = b >= a ? 1 : -1;
      gap = (m.$1(e + _swipe.gap, y).dx - a).abs();
    }
    return IgnorePointer(
      child: CustomPaint(size: box, painter: FxPainter(_shape?.map(m.$1), _charKey(_char), _charKey(_before), edge, dir, gap)),
    );
  }

  Widget _beautyRow(String label, int v, BeautyLevel Function(int) make) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(label, style: mono(12.5, bold: true, color: Colors.white)),
        ),
        for (final (i, t) in const [(0, '끔'), (1, '약'), (2, '중'), (3, '강')])
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Pick(t, on: v == i, onTap: () => _setBeauty(make(i))),
          ),
      ],
    ),
  );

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
      final film = _film, stamp = _stamp, flash = _flash == Flash.on, mirror = _rig.front, aspect = _aspect, beauty = _beauty, time = DateTime.now();
      final fxKey = _fx ? _charKey(_char) : null;
      final witchOn = fxKey != null;
      unawaited(() async {
        try {
          final (warps, shapes) = await photoFaces(raw, beauty, shapes: witchOn);
          final out = await compute(
            develop,
            DevelopJob(raw, film.id, stamp, flash, time, mirror: mirror, aspect: aspect, warps: warps, witch: witchOn && shapes.isNotEmpty ? WitchJob(shapes, fxKey, fxBytes[fxKey]) : null),
          );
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
    ..showSnackBar(
      SnackBar(
        content: Text(t, style: mono(13, color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: kInk,
      ),
    );

  // ---------- 화면 ----------

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    const shade = [Shadow(color: Colors.black54, blurRadius: 6)];
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (_, full) {
          _fullAspect = full.maxWidth / full.maxHeight;
          return Stack(
            children: [
              // 뷰파인더: 전체 화면(기본) 또는 3:4·1:1. 보이는 그대로 저장된다.
              Positioned.fill(
                child: Center(
                  child: _ratio == 0
                      ? _finder(Size(full.maxWidth, full.maxHeight))
                      : AspectRatio(
                          aspectRatio: _aspect,
                          child: LayoutBuilder(builder: (_, bc) => _finder(Size(bc.maxWidth, bc.maxHeight))),
                        ),
                ),
              ),
              // 위쪽 도구
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent]),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 6, 12, 18),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: _recording ? null : () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white, shadows: shade),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '> ${cam.code} · ${_film.code} <',
                                  style: mono(14, bold: true, color: Colors.white).copyWith(shadows: shade),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  _film.name,
                                  style: mono(11, color: Colors.white70).copyWith(shadows: shade),
                                ),
                              ],
                            ),
                          ),
                          _Tool(
                            icon: _flash == Flash.off ? Icons.flash_off_rounded : (_flash == Flash.auto ? Icons.flash_auto_rounded : Icons.flash_on_rounded),
                            on: _flash != Flash.off,
                            onTap: () => setState(() => _flash = Flash.values[(_flash.index + 1) % 3]),
                          ),
                          _Tool(
                            icon: Icons.aspect_ratio_rounded,
                            label: const ['전체', '3:4', '1:1'][_ratio],
                            wide: true,
                            on: _ratio != 0,
                            onTap: _recording ? () {} : () => setState(() => _ratio = (_ratio + 1) % 3),
                          ),
                          if (!_video)
                            _Tool(icon: Icons.timer_outlined, label: _timer == 0 ? null : '$_timer', on: _timer > 0, onTap: () => setState(() => _timer = _timer == 0 ? 3 : (_timer == 3 ? 10 : 0))),
                          _Tool(icon: Icons.grid_3x3_rounded, on: _grid, onTap: () => setState(() => _grid = !_grid)),
                          _Tool(icon: Icons.calendar_today_rounded, on: _stamp, onTap: () => setState(() => _stamp = !_stamp)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_fx && !_recording)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 70,
                  left: 24,
                  right: 24,
                  child: IgnorePointer(
                    child: Text(
                      _char == 0 ? '손으로 얼굴 앞을 휙 쓸어 보세요 — 다른 얼굴로 변신!' : '${fxChars[_char - 1].$2} · 한 번 더 쓸면 다음 얼굴',
                      textAlign: TextAlign.center,
                      style: mono(13, bold: true, color: Colors.white).copyWith(shadows: const [Shadow(color: Colors.black87, blurRadius: 8)]),
                    ),
                  ),
                ),
              if (_recording)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 70,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      color: const Color(0xFFE53935),
                      child: Text('● REC $_recText', style: mono(13, color: Colors.white, bold: true)),
                    ),
                  ),
                ),
              // 아래쪽 조작
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.black38, Colors.transparent], stops: [0, 0.7, 1]),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 26),
                        if (widget.face)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (var i = 0; i <= fxChars.length; i++) ...[
                                    Pick(
                                      i == 0 ? '원본' : fxChars[i - 1].$2,
                                      icon: i == 0 ? null : Icons.auto_awesome,
                                      on: _char == i,
                                      onTap: () {
                                        tick();
                                        setState(() {
                                          _before = _char;
                                          _char = i;
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        if (_beautyPanel)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            child: Column(children: [_beautyRow('브이라인', _beauty.vline, (i) => BeautyLevel(i, _beauty.nose)), _beautyRow('코', _beauty.nose, (i) => BeautyLevel(_beauty.vline, i))]),
                          ),
                        // 줌·밝기 빠른 버튼
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              if (_hasWide)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Pick('${_wideLabel.toStringAsFixed(1)}x', on: _wideOn, onTap: () => _zoomTo(0.5)),
                                ),
                              for (final z in [1.0, 2.0, 3.0])
                                if (z <= _rig.maxZoom || _rig.onWide)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Pick('${z.toInt()}x', on: !_wideOn && (_zoom - z).abs() < 0.05, onTap: () => _zoomTo(z)),
                                  ),
                              const Spacer(),
                              Pick('EV ${_ev >= 0 ? '+' : ''}${_ev.toStringAsFixed(1)}', icon: Icons.wb_sunny_outlined, on: _ev != 0, onTap: () => _setEv(0)),
                              if (_locked) ...[const SizedBox(width: 6), Pick('고정 풀기', icon: Icons.lock_outline_rounded, on: true, onTap: _resetFocus)],
                            ],
                          ),
                        ),
                        // 필름 바꾸기
                        SizedBox(
                          height: 46,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            children: [
                              for (final f in cam.films)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () => _pickFilm(f),
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                                      decoration: BoxDecoration(
                                        color: f.id == _film.id ? kInk : Colors.white,
                                        border: Border.all(color: f.id == _film.id ? kInk : kLine),
                                      ),
                                      child: Row(
                                        children: [
                                          Swatch(f, width: 34, height: 22),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${f.code} ${f.name}',
                                            style: mono(12, color: f.id == _film.id ? Colors.white : kInk, bold: f.id == _film.id),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // 사진 / 동영상
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                right: 16,
                                child: Pick('보정', icon: Icons.face_retouching_natural, on: _beauty.on || _beautyPanel, onTap: () => setState(() => _beautyPanel = !_beautyPanel)),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (final v in [false, true])
                                    GestureDetector(
                                      onTap: _recording || _busy
                                          ? null
                                          : () {
                                              tick();
                                              setState(() => _video = v);
                                            },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                        child: Text(
                                          v ? '동영상' : '사진',
                                          style: mono(13.5, bold: _video == v, color: _video == v ? kOrange : Colors.white70).copyWith(shadows: shade),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: _recording
                                    ? null
                                    : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GalleryScreen())).then((_) async {
                                        final p = await listPhotos();
                                        if (mounted) setState(() => _last = p.isEmpty ? null : p.first);
                                      }),
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(color: kLine, width: 1.5),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _last == null ? const Icon(Icons.photo_library_outlined, color: kMute) : Image.file(_last!, fit: BoxFit.cover, cacheWidth: 200),
                                      if (_developing > 0)
                                        Container(
                                          color: Colors.black45,
                                          alignment: Alignment.center,
                                          child: const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _video ? _toggleRec : _shoot,
                                child: Container(
                                  width: 82,
                                  height: 82,
                                  padding: EdgeInsets.all(_recording ? 22 : 6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    border: Border.all(color: kInk, width: 3),
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    decoration: BoxDecoration(
                                      shape: _recording ? BoxShape.rectangle : BoxShape.circle,
                                      borderRadius: _recording ? BorderRadius.circular(5) : null,
                                      color: _busy ? Colors.black26 : (_video ? const Color(0xFFE53935) : kOrange),
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _recording
                                    ? null
                                    : () {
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
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(color: kLine, width: 1.5),
                                  ),
                                  child: Icon(Icons.cameraswitch_outlined, color: _recording ? kMute : kInk),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_screenFlash) Positioned.fill(child: Container(color: Colors.white)),
            ],
          );
        },
      ),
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
      child: Stack(
        fit: StackFit.expand,
        children: [
          Viewfinder(rig: _rig, film: _film, flash: _flash == Flash.on, warp: _boxWarp(box)),
          _witchLayer(box),
          if (_grid) const IgnorePointer(child: CustomPaint(painter: _GridPainter())),
          if (_stamp)
            Positioned(
              right: 14,
              bottom: 12,
              child: Text(
                stampText(DateTime.now()),
                style: const TextStyle(
                  color: kOrange,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  shadows: [Shadow(color: Color(0xAAFF5A00), blurRadius: 6)],
                ),
              ),
            ),
          if (_focus != null) _focusBox(box),
          if (_zoom > 1.05) Positioned(top: 10, left: 0, right: 0, child: Center(child: _badge('${_zoom.toStringAsFixed(1)}x'))),
          if (_locked) Positioned(top: 10, left: 10, child: _badge('AE/AF 고정')),
          if (_count != null)
            Center(
              child: Text(
                '$_count',
                style: title(110, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 18, color: Colors.black54)]),
              ),
            ),
          if (_blink) Container(color: Colors.white),
        ],
      ),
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
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(border: Border.all(color: _locked ? kOrange : const Color(0xFFFFD54A), width: 1.5)),
              ),
              // 밝기 막대 (위아래로 밀어 조절)
              Positioned(
                left: s + 14,
                top: 0,
                child: Container(width: 1.4, height: s, color: const Color(0xFFFFD54A)),
              ),
              Positioned(
                left: s + 5,
                top: evY - 9,
                child: const Icon(Icons.wb_sunny_rounded, size: 19, color: Color(0xFFFFD54A)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  final IconData icon;
  final String? label;
  final bool on;
  final bool wide;
  final VoidCallback onTap;
  const _Tool({required this.icon, required this.on, required this.onTap, this.label, this.wide = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () {
      tick();
      onTap();
    },
    child: Container(
      width: wide ? 58 : 40,
      height: 36,
      margin: const EdgeInsets.only(left: 5),
      decoration: BoxDecoration(
        color: on ? kInk : Colors.white,
        border: Border.all(color: on ? kInk : kLine),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: on ? Colors.white : kInk),
          if (label != null) Text(label!, style: mono(10, color: on ? Colors.white : kInk, bold: true)),
        ],
      ),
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
