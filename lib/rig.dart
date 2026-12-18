import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'beauty.dart';
import 'look.dart';
import 'ui.dart';

/// 카메라 연결·전환·노출·줌 범위를 한곳에서 관리한다(디카 화면과 네컷 화면이 같이 쓴다).
class Rig extends ChangeNotifier {
  /// 동영상 소리까지 받을지(디카 화면). 마이크 권한이 없으면 소리 없이 연다.
  bool audio;
  Rig({this.audio = false});
  List<CameraDescription> cams = [];
  /// 뒤 기본 카메라·초광각 카메라 위치(없으면 -1).
  int main = -1, wide = -1;
  CameraController? ctl;
  int index = 0;
  String? error;
  double minEv = 0, maxEv = 0, evStep = 0;
  double minZoom = 1, maxZoom = 1;
  bool _disposed = false;

  CameraDescription? get desc => cams.isEmpty ? null : cams[index];
  bool get front => desc?.lensDirection == CameraLensDirection.front;
  bool get ready => ctl?.value.isInitialized ?? false;

  Future<void> start({bool preferFront = false}) async {
    try {
      cams = await availableCameras();
      if (cams.isEmpty) {
        error = '카메라를 찾지 못했어요';
        notifyListeners();
        return;
      }
      final want = preferFront ? CameraLensDirection.front : CameraLensDirection.back;
      main = cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      wide = cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back && c.lensType == CameraLensType.ultraWide);
      if (main >= 0 && cams[main].lensType == CameraLensType.ultraWide) {
        final m = cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back && c.lensType != CameraLensType.ultraWide);
        if (m >= 0) main = m;
      }
      // 안드로이드는 렌즈 종류를 안 알려 준다: 뒤 카메라가 하나 더 있으면 대개 초광각.
      if (wide < 0 && Platform.isAndroid && main >= 0) {
        wide = cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back && cams.indexOf(c) != main);
      }
      index = want == CameraLensDirection.back && main >= 0 ? main : cams.indexWhere((c) => c.lensDirection == want);
      if (index < 0) index = 0;
      await open();
    } catch (e) {
      error = '카메라를 열지 못했어요\n$e';
      notifyListeners();
    }
  }

  Future<void> open() async {
    final old = ctl;
    ctl = null;
    notifyListeners();
    await old?.dispose();
    if (_disposed) return;
    final c = CameraController(
      cams[index],
      ResolutionPreset.veryHigh,
      enableAudio: audio,
      // 영상 흐름(움짤)용 형식. 사진은 따로 JPEG로 나온다.
      imageFormatGroup: Platform.isIOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.nv21,
    );
    try {
      await c.initialize();
      if (_disposed) return c.dispose();
      await c.setFlashMode(FlashMode.off);
      try {
        minEv = await c.getMinExposureOffset();
        maxEv = await c.getMaxExposureOffset();
        evStep = await c.getExposureOffsetStepSize();
      } catch (_) {
        minEv = maxEv = 0;
      }
      try {
        minZoom = await c.getMinZoomLevel();
        maxZoom = await c.getMaxZoomLevel();
      } catch (_) {
        minZoom = maxZoom = 1;
      }
      ctl = c;
      error = null;
    } on CameraException catch (e) {
      if (audio && e.code.toLowerCase().contains('audio')) {
        audio = false;
        await c.dispose();
        return open();
      }
      error = e.code == 'CameraAccessDenied' ? '설정에서 카메라 권한을 허용해 주세요' : '카메라 오류: ${e.description}';
    }
    notifyListeners();
  }

  bool get onWide => wide >= 0 && index == wide;

  Future<void> use(int i) async {
    if (i < 0 || i == index) return;
    index = i;
    await open();
  }

  Future<void> flip() async {
    if (cams.length < 2) return;
    final dir = front ? CameraLensDirection.back : CameraLensDirection.front;
    final i = dir == CameraLensDirection.back && main >= 0 ? main : cams.indexWhere((c) => c.lensDirection == dir);
    index = i >= 0 ? i : (index + 1) % cams.length;
    await open();
  }

  /// 필름 기본 노출 + 사용자가 올린/내린 값.
  Future<double> setEv(double ev) async {
    final c = ctl;
    if (c == null || maxEv <= minEv) return 0;
    var v = ev.clamp(minEv, maxEv);
    if (evStep > 0) v = (v / evStep).round() * evStep;
    try {
      return await c.setExposureOffset(v);
    } catch (_) {
      return 0;
    }
  }

  Future<void> pause() async {
    final c = ctl;
    ctl = null;
    notifyListeners();
    await c?.dispose();
  }

  @override
  void dispose() {
    _disposed = true;
    ctl?.dispose();
    super.dispose();
  }
}

/// 3:4 뷰파인더: 카메라 화면을 꽉 채워 자르고 필름 느낌을 씌운다.
class Viewfinder extends StatelessWidget {
  final Rig rig;
  final Film film;
  final bool flash;
  /// 얼굴 보정(뷰파인더 상자 기준). null이면 그대로.
  final Warp? warp;
  const Viewfinder({super.key, required this.rig, required this.film, this.flash = false, this.warp});

  /// 뷰파인더 안 좌표(0~1) → 카메라 전체 화면 좌표(0~1). 꽉 채우며 잘린 만큼 보정.
  static Offset toSensor(Offset local, Size box, CameraController c) {
    final ps = c.value.previewSize;
    final pw = ps == null ? 3.0 : ps.height, ph = ps == null ? 4.0 : ps.width;
    final s = (box.width / pw) > (box.height / ph) ? box.width / pw : box.height / ph;
    final dw = pw * s, dh = ph * s;
    final x = (local.dx + (dw - box.width) / 2) / dw, y = (local.dy + (dh - box.height) / 2) / dh;
    return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final c = rig.ctl;
    if (rig.error != null) {
      return Container(color: Colors.black, alignment: Alignment.center, padding: const EdgeInsets.all(20), child: Text(rig.error!, textAlign: TextAlign.center, style: mono(13, color: Colors.white)));
    }
    if (c == null || !c.value.isInitialized) {
      return Container(color: Colors.black, child: const Center(child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2)));
    }
    final ps = c.value.previewSize;
    final w = ps == null ? 3.0 : ps.height;
    final h = ps == null ? 4.0 : ps.width;
    return ColoredBox(
      color: Colors.black,
      child: ClipRect(
        child: FilmLook(
          film: film,
          flash: flash,
          child: () {
            final box = FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: w, height: h, child: CameraPreview(c)));
            final f = warp == null ? null : beautyFilter(warp!);
            return f == null ? box : ImageFiltered(imageFilter: f, child: box);
          }(),
        ),
      ),
    );
  }
}

/// 한 장 찍어 원본 바이트를 돌려준다.
Future<Uint8List> snap(CameraController c) async {
  final shot = await c.takePicture();
  final bytes = await File(shot.path).readAsBytes();
  try {
    File(shot.path).deleteSync();
  } catch (_) {}
  return bytes;
}
