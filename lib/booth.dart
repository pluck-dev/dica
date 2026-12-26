import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'frame.dart';
import 'look.dart';
import 'rig.dart';
import 'store.dart';
import 'timelapse.dart';
import 'ui.dart';

/// 네컷 사진관 설정.
class ShootPlan {
  final Camera cam;
  final Film film;
  final Layout layout;
  final FrameColor color;
  final int delay; // 컷마다 세는 초
  final bool pick; // 넉넉히 찍고 골라 담기
  final String message;
  const ShootPlan({required this.cam, required this.film, required this.layout, required this.color, this.delay = 3, this.pick = true, this.message = ''});

  /// 인생네컷 기계처럼 넉넉히 찍는 장수(4컷이면 8장).
  int get shots => !pick ? layout.cuts : (layout.cuts >= 6 ? 8 : math.min(layout.cuts * 2, 8));
}

final boothLayouts = layouts.where((l) => !l.single).toList();

// ---------------- 1. 프레임 ----------------

class BoothSetupScreen extends StatefulWidget {
  final Camera cam;
  final Film film;
  const BoothSetupScreen({super.key, required this.cam, required this.film});

  @override
  State<BoothSetupScreen> createState() => _BoothSetupScreenState();
}

class _BoothSetupScreenState extends State<BoothSetupScreen> {
  late Film _film = widget.film;
  Layout _layout = boothLayouts.first;
  FrameColor _color = frameColors.first;
  int _delay = 3;
  bool _pick = true;
  final _msg = TextEditingController();

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  ShootPlan get _plan => ShootPlan(cam: widget.cam, film: _film, layout: _layout, color: _color, delay: _delay, pick: _pick, message: _msg.text);

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _BoothHeader(step: 1, onBack: () => Navigator.pop(context)),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kCard, border: Border.all(color: kLine)),
                child: Row(children: [
                  CameraArt(cam: cam, width: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('> ${cam.code} <', style: mono(15, bold: true)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final f in cam.films) Pick('${f.code} ${f.name}', on: f.id == _film.id, onTap: () => setState(() => _film = f)),
                      ]),
                    ]),
                  ),
                ]),
              ),
              const Section('FRAME'),
              SizedBox(
                height: 196,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: boothLayouts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final l = boothLayouts[i];
                    final sel = l.id == _layout.id;
                    return GestureDetector(
                      onTap: () {
                        tick();
                        setState(() => _layout = l);
                      },
                      child: Container(
                        width: 120,
                        padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
                        decoration: BoxDecoration(color: sel ? Colors.white : kCard, border: Border.all(color: sel ? kInk : kLine, width: sel ? 1.6 : 1)),
                        child: Column(children: [
                          Expanded(child: Center(child: LayoutThumb(layout: l, color: _color, height: 124))),
                          const SizedBox(height: 8),
                          Text(l.code, style: mono(12, bold: sel)),
                          Text(l.name, style: mono(10, color: kMute)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              const Section('COLOR'),
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final c in frameColors)
                  GestureDetector(
                    onTap: () {
                      tick();
                      setState(() => _color = c);
                    },
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle, border: Border.all(color: c.name == _color.name ? kInk : Colors.black12, width: c.name == _color.name ? 2.4 : 1)),
                      ),
                      const SizedBox(height: 4),
                      Text(c.name, style: mono(10, color: c.name == _color.name ? kInk : kMute)),
                    ]),
                  ),
              ]),
              const Section('TIMER'),
              Wrap(spacing: 8, children: [for (final t in const [3, 5, 10]) Pick('$t초', on: _delay == t, onTap: () => setState(() => _delay = t))]),
              const Section('SHOTS'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Pick('넉넉히 ${ShootPlan(cam: cam, film: _film, layout: _layout, color: _color).shots}장 → 골라 담기', on: _pick, onTap: () => setState(() => _pick = true)),
                Pick('딱 ${_layout.cuts}장', on: !_pick, onTap: () => setState(() => _pick = false)),
              ]),
              const Section('MESSAGE'),
              TextField(
                controller: _msg,
                maxLength: 18,
                style: mono(15),
                decoration: InputDecoration(
                  hintText: '프레임 아래 문구 (예: 부산 데이트 ♥)',
                  hintStyle: mono(13, color: kMute),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  border: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: kLine)),
                  enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: kLine)),
                  focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: kInk, width: 1.4)),
                ),
              ),
              Text(
                _pick
                    ? '$_delay초씩 세며 ${_plan.shots}장을 찍어요. 다 찍으면 ${_layout.cuts}장을 골라 담고, 찍는 과정은 빨리감기 움짤로 만들어 드려요.'
                    : '$_delay초씩 세며 ${_layout.cuts}장을 찍고 바로 프레임으로 만들어요. 찍는 과정은 빨리감기 움짤로 만들어 드려요.',
                style: mono(11.5, color: kMute, height: 1.5),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: BracketButton('START!', filled: true, size: 19, onTap: () {
                FocusScope.of(context).unfocus();
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => BoothShootScreen(plan: _plan)));
              }),
            ),
          ),
        ]),
      ),
    );
  }
}

class _BoothHeader extends StatelessWidget {
  final int step;
  final VoidCallback? onBack;
  const _BoothHeader({required this.step, this.onBack});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 16, 6),
        child: Column(children: [
          Row(children: [
            if (onBack != null)
              IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: kInk))
            else
              const SizedBox(width: 48, height: 48),
            Text('4 CUT 네컷 사진관', style: title(15)),
          ]),
          Padding(padding: const EdgeInsets.only(left: 12), child: StepBar(steps: StepBar.booth, current: step)),
        ]),
      );
}

// ---------------- 2. 촬영 ----------------

class BoothShootScreen extends StatefulWidget {
  final ShootPlan plan;
  const BoothShootScreen({super.key, required this.plan});

  @override
  State<BoothShootScreen> createState() => _BoothShootScreenState();
}

class _BoothShootScreenState extends State<BoothShootScreen> {
  final _rig = Rig();
  bool _flash = false;
  bool _running = false, _screenFlash = false, _blink = false;
  int? _count;
  int _taken = 0;
  bool _closed = false;
  TimelapseRecorder? _rec;
  final _thumbs = <Uint8List>[];

  ShootPlan get _p => widget.plan;

  @override
  void initState() {
    super.initState();
    _rig.addListener(() {
      if (mounted) setState(() {});
      if (_rig.ready) _rig.setEv(_p.film.ev);
    });
    _rig.start(preferFront: true);
  }

  @override
  void dispose() {
    _closed = true;
    _stopRec();
    _rig.dispose();
    super.dispose();
  }

  Future<void> _startRec() async {
    final c = _rig.ctl;
    if (c == null) return;
    _rec = TimelapseRecorder(sensorOrientation: _rig.desc!.sensorOrientation, mirror: _rig.front);
    try {
      await c.startImageStream(_rec!.onImage);
    } catch (_) {
      _rec = null; // 영상 흐름을 못 쓰는 폰이면 움짤 없이
    }
  }

  void _stopRec() {
    final c = _rig.ctl;
    if (c != null && c.value.isStreamingImages) c.stopImageStream().catchError((_) {});
  }

  Future<void> _run() async {
    final c = _rig.ctl;
    if (c == null || _running || !c.value.isInitialized) return;
    setState(() {
      _running = true;
      _taken = 0;
      _thumbs.clear();
    });
    await _startRec();
    final jobs = <Future<Uint8List>>[];
    try {
      for (var i = 0; i < _p.shots; i++) {
        _rec?.shot = i + 1;
        for (var n = _p.delay; n >= 1; n--) {
          if (_closed) return;
          setState(() => _count = n);
          _rec?.count = n;
          tick();
          await Future.delayed(const Duration(milliseconds: 950));
        }
        if (_closed) return;
        setState(() => _count = null);
        _rec?.count = 0;
        if (_flash) {
          setState(() => _screenFlash = true);
          await Future.delayed(const Duration(milliseconds: 240));
        }
        _rec?.flashNext = true;
        final raw = await snap(c);
        if (!mounted) return;
        setState(() {
          _screenFlash = false;
          _blink = true;
          _taken = i + 1;
        });
        HapticFeedback.mediumImpact();
        Future.delayed(const Duration(milliseconds: 110), () {
          if (mounted) setState(() => _blink = false);
        });
        final job = compute(develop, DevelopJob(raw, _p.film.id, false, _flash, DateTime.now(), mirror: _rig.front, aspect: _p.layout.cellAspect));
        jobs.add(job);
        job.then((b) {
          if (mounted) setState(() => _thumbs.add(b));
        });
        await Future.delayed(const Duration(milliseconds: 500));
      }
      _stopRec();
      setState(() => _count = 0); // 현상 중
      final shots = await Future.wait(jobs);
      if (!mounted) return;
      setState(() => _count = null);
      final frames = List<TlFrame>.of(_rec?.frames ?? const []);
      if (shots.length > _p.layout.cuts) {
        await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SelectScreen(plan: _p, shots: shots, frames: frames)));
      } else {
        await finishBooth(context, _p, shots, frames, all: shots, replace: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('못 찍었어요: $e', style: mono(13, color: Colors.white)), backgroundColor: kInk));
      }
    } finally {
      _stopRec();
      if (mounted) {
        setState(() {
          _running = false;
          _screenFlash = false;
          _count = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        SafeArea(
          child: Column(children: [
            _BoothHeader(step: 2, onBack: _running ? null : () => Navigator.pop(context)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(children: [
                Expanded(child: Text('> ${_p.cam.code} · ${_p.film.name} · ${_p.layout.code} <', style: mono(12.5, bold: true), overflow: TextOverflow.ellipsis)),
                Pick('플래시', icon: _flash ? Icons.flash_on_rounded : Icons.flash_off_rounded, on: _flash, onTap: () => setState(() => _flash = !_flash)),
              ]),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine)),
                    child: AspectRatio(
                      aspectRatio: _p.layout.cellAspect,
                      child: Stack(fit: StackFit.expand, children: [
                        Viewfinder(rig: _rig, film: _p.film, flash: _flash),
                        if (_running && _count != 0)
                          Positioned(right: 10, top: 10, child: _badge('${math.min(_taken + 1, _p.shots)} / ${_p.shots}')),
                        if (_count != null)
                          Container(
                            color: Colors.black26,
                            alignment: Alignment.center,
                            child: _count == 0
                                ? Column(mainAxisSize: MainAxisSize.min, children: [
                                    const CircularProgressIndicator(color: Colors.white),
                                    const SizedBox(height: 14),
                                    Text('> 현상 중 <', style: mono(15, color: Colors.white)),
                                  ])
                                : Text('$_count', style: title(110, color: Colors.white).copyWith(shadows: const [Shadow(blurRadius: 18, color: Colors.black54)])),
                          ),
                        if (_blink) Container(color: Colors.white),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            // 찍힌 컷이 아래에 쌓인다
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                itemCount: _p.shots,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) => Container(
                  width: 39,
                  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: i < _taken ? kInk : kLine)),
                  child: i < _thumbs.length ? Image.memory(_thumbs[i], fit: BoxFit.cover, cacheWidth: 120, gaplessPlayback: true) : Center(child: Text('${i + 1}', style: mono(11, color: kMute))),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const SizedBox(width: 56),
                GestureDetector(
                  onTap: _run,
                  child: Container(
                    width: 82,
                    height: 82,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: kInk, width: 3)),
                    child: Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, color: _running ? Colors.black26 : kOrange),
                      alignment: Alignment.center,
                      child: Text(_running ? '촬영 중' : 'START', style: mono(12, color: Colors.white, bold: true)),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _running ? null : () => _rig.flip(),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine, width: 1.5)),
                    child: Icon(Icons.cameraswitch_outlined, color: _running ? kMute : kInk),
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

  Widget _badge(String t) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), color: Colors.black54, child: Text(t, style: mono(13, color: Colors.white, bold: true)));
}

/// 고른 컷으로 프레임을 만들어 저장하고 완성 화면으로.
Future<void> finishBooth(BuildContext context, ShootPlan plan, List<Uint8List> chosen, List<TlFrame> frames, {List<Uint8List> all = const [], bool replace = false}) async {
  final framed = await compose(chosen, plan.layout, plan.color, cam: plan.cam, film: plan.film, time: DateTime.now(), message: plan.message);
  final (file, ok) = await savePhoto(framed);
  if (!context.mounted) return;
  final route = MaterialPageRoute(builder: (_) => BoothResultScreen(plan: plan, file: file, savedToGallery: ok, frames: frames, framed: framed, shots: all));
  if (replace) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
  }
}

// ---------------- 3. 고르기 ----------------

class SelectScreen extends StatefulWidget {
  final ShootPlan plan;
  final List<Uint8List> shots;
  final List<TlFrame> frames;
  const SelectScreen({super.key, required this.plan, required this.shots, required this.frames});

  @override
  State<SelectScreen> createState() => _SelectScreenState();
}

class _SelectScreenState extends State<SelectScreen> {
  final List<int> _chosen = [];
  bool _busy = false;

  int get _need => widget.plan.layout.cuts;

  void _tap(int i) {
    tick();
    setState(() {
      if (_chosen.contains(i)) {
        _chosen.remove(i);
      } else if (_chosen.length < _need) {
        _chosen.add(i);
      }
    });
  }

  Future<void> _done() async {
    if (_chosen.length != _need || _busy) return;
    setState(() => _busy = true);
    try {
      await finishBooth(context, widget.plan, [for (final i in _chosen) widget.shots[i]], widget.frames, all: widget.shots, replace: true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('프레임을 못 만들었어요: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final full = _chosen.length == _need;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const _BoothHeader(step: 3),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
            child: Row(children: [
              Expanded(child: Text('> SELECT ${_chosen.length} / $_need <', style: mono(18, bold: true))),
              if (_chosen.isNotEmpty) TextButton(onPressed: () => setState(_chosen.clear), child: Text('다시 고르기', style: mono(13, color: kTeal))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Align(alignment: Alignment.centerLeft, child: Text('넣을 사진을 순서대로 눌러 주세요. 다시 누르면 빠져요.', style: mono(12, color: kMute))),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: widget.plan.layout.cellAspect),
              itemCount: widget.shots.length,
              itemBuilder: (_, i) {
                final n = _chosen.indexOf(i);
                final on = n >= 0;
                return GestureDetector(
                  onTap: () => _tap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: EdgeInsets.all(on ? 5 : 3),
                    color: on ? kInk : Colors.white,
                    child: Stack(fit: StackFit.expand, children: [
                      Image.memory(widget.shots[i], fit: BoxFit.cover, cacheWidth: 400, gaplessPlayback: true),
                      if (!on && full) Container(color: Colors.white54),
                      if (on)
                        Positioned(
                          left: 6,
                          top: 6,
                          child: Container(width: 30, height: 30, alignment: Alignment.center, color: kOrange, child: Text('${n + 1}', style: mono(16, color: Colors.white, bold: true))),
                        ),
                    ]),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: _busy
                ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kTeal)),
                    const SizedBox(width: 10),
                    Text('프레임 만드는 중', style: mono(13)),
                  ])
                : SizedBox(width: double.infinity, child: BracketButton('PRINT!', filled: true, size: 19, onTap: full ? _done : null)),
          ),
        ]),
      ),
    );
  }
}

// ---------------- 4. 완성 ----------------

class BoothResultScreen extends StatefulWidget {
  final ShootPlan plan;
  final File file;
  final bool savedToGallery;
  final List<TlFrame> frames;
  final Uint8List framed;
  final List<Uint8List> shots; // 찍은 컷 전부(현상본) — 움짤 색을 사진에 맞추는 기준
  const BoothResultScreen({super.key, required this.plan, required this.file, required this.savedToGallery, required this.frames, required this.framed, this.shots = const []});

  @override
  State<BoothResultScreen> createState() => _BoothResultScreenState();
}

class _BoothResultScreenState extends State<BoothResultScreen> {
  File? _gif;
  String? _gifError;
  bool _showGif = false;

  @override
  void initState() {
    super.initState();
    _makeGif();
  }

  Future<void> _makeGif() async {
    if (widget.frames.length < 3) {
      setState(() => _gifError = '이 폰에서는 촬영 영상을 못 받아서 움짤을 만들지 못했어요');
      return;
    }
    try {
      final bytes = await compute(makeTimelapseGif, GifJob(widget.frames, widget.plan.film.id, widget.framed, widget.plan.shots, shots: widget.shots));
      final (f, _) = await savePhoto(bytes, ext: 'gif');
      if (mounted) setState(() => _gif = f);
    } catch (e) {
      if (mounted) setState(() => _gifError = '움짤을 못 만들었어요: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final showing = _showGif && _gif != null ? _gif! : widget.file;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const _BoothHeader(step: 4),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(children: [
              Pick('사진', icon: Icons.photo_outlined, on: !_showGif, onTap: () => setState(() => _showGif = false)),
              const SizedBox(width: 8),
              Pick(_gif == null ? (_gifError == null ? '움짤 만드는 중…' : '움짤 없음') : '움짤 (빨리감기)', icon: Icons.fast_forward_rounded, on: _showGif, onTap: () {
                if (_gif != null) setState(() => _showGif = true);
              }),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Center(
                child: DecoratedBox(
                  decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 22, offset: Offset(0, 10))]),
                  child: Image.file(showing, key: ValueKey(showing.path), gaplessPlayback: true),
                ),
              ),
            ),
          ),
          Text(
            _gifError ?? (widget.savedToGallery ? '사진${_gif != null ? '과 움짤' : ''}을 갤러리 "디카" 앨범에 저장했어요' : '앱 앨범에 저장했어요 (갤러리 권한이 없어요)'),
            textAlign: TextAlign.center,
            style: mono(12, color: kMute),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(children: [
              Expanded(child: BracketButton('보내기', size: 15, onTap: () => SharePlus.instance.share(ShareParams(files: [XFile(showing.path)])))),
              const SizedBox(width: 10),
              Expanded(child: BracketButton('처음으로', filled: true, size: 15, onTap: () => Navigator.of(context).popUntil((r) => r.isFirst))),
            ]),
          ),
        ]),
      ),
    );
  }
}
