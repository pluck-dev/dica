import 'package:flutter/material.dart';

import 'booth.dart';
import 'camera_screen.dart';
import 'gallery.dart';
import 'look.dart';
import 'ui.dart';

enum Mode { dica, booth, face }

/// 첫 화면: 위에서 모드(디카 촬영 / 네컷 사진관)를 고르고, 아래에서 카메라를 고른다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Mode _mode = Mode.dica;
  int _kind = 0; // 0 전체, 1 디카, 2 DSLR·미러리스

  Future<void> _open(Camera cam) async {
    final film = await showModalBottomSheet<Film>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPaper,
      shape: const RoundedRectangleBorder(),
      builder: (_) => CameraSheet(cam: cam, mode: _mode),
    );
    if (film == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _mode == Mode.booth
            ? BoothSetupScreen(cam: cam, film: film)
            : CameraScreen(cam: cam, film: film, face: _mode == Mode.face),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 8, 0),
              child: Row(
                children: [
                  Text('D I C A', style: title(22)),
                  const Spacer(),
                  IconButton(
                    tooltip: '앨범',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const GalleryScreen()),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, color: kInk),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ModeTab(
                        code: 'DICA',
                        label: '디카 촬영',
                        sub: '한 장씩 · 동영상',
                        icon: Icons.photo_camera_outlined,
                        on: _mode == Mode.dica,
                        onTap: () => setState(() => _mode = Mode.dica),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ModeTab(
                        code: '4 CUT',
                        label: '네컷 사진관',
                        sub: '연속 촬영 · 움짤',
                        icon: Icons.view_agenda_outlined,
                        on: _mode == Mode.booth,
                        onTap: () => setState(() => _mode = Mode.booth),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ModeTab(
                        code: 'FACE',
                        label: '얼굴 필터',
                        sub: '손 포털 · 보정',
                        icon: Icons.face_retouching_natural,
                        on: _mode == Mode.face,
                        onTap: () => setState(() => _mode = Mode.face),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  Section(switch (_mode) {
                    Mode.dica => 'CAMERA · 찍을 디카를 골라 주세요',
                    Mode.booth => 'CAMERA · 네컷에 쓸 디카를 골라 주세요',
                    Mode.face => 'CAMERA · 얼굴 필터에 입힐 디카 색',
                  }),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final (i, t) in const [
                          (0, '전체'),
                          (1, '디카'),
                          (2, 'DSLR · 미러리스'),
                        ])
                          Padding(
                            padding: EdgeInsets.zero,
                            child: Pick(
                              '$t ${cameras.where((c) => i == 0 || (i == 2) == c.big).length}',
                              on: _kind == i,
                              onTap: () => setState(() => _kind = i),
                            ),
                          ),
                      ],
                    ),
                  ),
                  for (final c in cameras.where(
                    (c) => _kind == 0 || (_kind == 2) == c.big,
                  ))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CameraCard(cam: c, onTap: () => _open(c)),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '* 기종 색감은 리뷰·기사에 나온 경향을 과장해서 옮긴 거예요. 실제 카메라와 똑같지는 않아요.',
                    style: mono(10.5, color: kMute, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String code, label, sub;
  final IconData icon;
  final bool on;
  final VoidCallback onTap;
  const _ModeTab({
    required this.code,
    required this.label,
    required this.sub,
    required this.icon,
    required this.on,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = on ? Colors.white : kInk;
    return GestureDetector(
      onTap: () {
        tick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        decoration: BoxDecoration(
          color: on ? kInk : Colors.white,
          border: Border.all(color: on ? kInk : kLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    '> $code <',
                    style: mono(
                      11,
                      color: on ? kOrange : kMute,
                      bold: true,
                      spacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label, style: mono(15, color: fg, bold: true)),
            ),
            const SizedBox(height: 3),
            Text(sub, style: mono(10.5, color: on ? Colors.white70 : kMute)),
          ],
        ),
      ),
    );
  }
}

class _CameraCard extends StatelessWidget {
  final Camera cam;
  final VoidCallback onTap;
  const _CameraCard({required this.cam, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kCard,
          border: Border.all(color: kLine),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                CameraArt(cam: cam, width: 104),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final f in cam.films)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Swatch(f, width: 48, height: 22),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '>  ${cam.code}  <',
                    style: mono(17, bold: true, spacing: 1.2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    cam.tagEn.replaceAll('\n', ' / '),
                    style: mono(10.5, color: kTeal, spacing: 1),
                  ),
                  const SizedBox(height: 8),
                  Text(cam.desc, style: mono(13, height: 1.45)),
                  const SizedBox(height: 6),
                  Text(
                    '어울려요 · ${cam.best}',
                    style: mono(11, color: kMute, height: 1.4),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.chevron_right_rounded, color: kMute),
            ),
          ],
        ),
      ),
    );
  }
}

/// 카메라 설명 + 필름 고르기 (종이 바탕, 다른 화면과 같은 모양).
class CameraSheet extends StatefulWidget {
  final Camera cam;
  final Mode mode;
  const CameraSheet({super.key, required this.cam, required this.mode});

  @override
  State<CameraSheet> createState() => _CameraSheetState();
}

class _CameraSheetState extends State<CameraSheet> {
  late Film _film = widget.cam.films.first;

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      maxChildSize: 0.95,
      builder: (_, sc) => Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 10),
            color: Colors.black26,
          ),
          Expanded(
            child: ListView(
              controller: sc,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '>  ${cam.code}  <',
                        style: mono(20, bold: true, spacing: 1.2),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: kInk),
                    ),
                  ],
                ),
                Text(
                  'REF · ${cam.model}${cam.spec.isEmpty ? '' : '  ·  ${cam.spec}'}',
                  style: mono(11, color: kMute),
                ),
                const SizedBox(height: 14),
                Center(child: CameraArt(cam: cam, width: 220)),
                if (cam.credit.isNotEmpty)
                  Center(
                    child: Text(
                      '사진 · ${cam.credit}',
                      style: mono(9.5, color: kMute),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    cam.tagEn.replaceAll('\n', '  ·  '),
                    style: mono(12, color: kTeal, spacing: 1.5),
                  ),
                ),
                const Section('ABOUT'),
                Text(cam.story, style: mono(13.5, height: 1.6)),
                const SizedBox(height: 12),
                _Line(
                  icon: Icons.place_outlined,
                  label: '어울리는 장면',
                  text: cam.best,
                ),
                const SizedBox(height: 6),
                _Line(
                  icon: Icons.lightbulb_outline_rounded,
                  label: '찍는 요령',
                  text: cam.tip,
                ),
                Section('FILM · ${cam.films.length}'),
                for (final f in cam.films)
                  GestureDetector(
                    onTap: () {
                      tick();
                      setState(() => _film = f);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: f.id == _film.id ? Colors.white : kCard,
                        border: Border.all(
                          color: f.id == _film.id ? kInk : kLine,
                          width: f.id == _film.id ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Swatch(f, width: 78, height: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FILM ${f.code} · ${f.name}',
                                  style: mono(14, bold: true),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  f.mood,
                                  style: mono(11.5, color: kMute, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            f.id == _film.id
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: f.id == _film.id ? kInk : kMute,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: SizedBox(
                width: double.infinity,
                child: BracketButton(
                  switch (widget.mode) {
                    Mode.dica => '이 디카로 찍기',
                    Mode.booth => '네컷 프레임 고르기',
                    Mode.face => '얼굴 필터로 찍기',
                  },
                  filled: true,
                  size: 17,
                  onTap: () => Navigator.pop(context, _film),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String label, text;
  const _Line({required this.icon, required this.label, required this.text});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: kTeal),
      const SizedBox(width: 6),
      Text('$label  ', style: mono(12, color: kTeal, bold: true)),
      Expanded(child: Text(text, style: mono(12, height: 1.45))),
    ],
  );
}
