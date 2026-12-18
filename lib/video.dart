import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import 'look.dart';

/// 동영상 현상 결과.
enum VideoResult { film, raw, failed }

class _Prep {
  final Film film;
  final int w, h;
  final String stamp;
  const _Prep(this.film, this.w, this.h, this.stamp);
}

(String, Uint8List?) _prepare(_Prep p) => (filmCube(p.film), p.stamp.isEmpty ? null : stampPng(p.w, p.h, p.stamp));

int _even(num v) => (v / 2).round() * 2;

/// 찍은 영상에 사진과 같은 필름 색·질감·날짜를 입혀 갤러리 "디카" 앨범에 저장한다.
/// 색 입히기가 실패하면 원본이라도 저장한다.
Future<VideoResult> developVideo(String rawPath, Film f, {required bool stamp, required bool mirror, required double aspect, required DateTime time}) async {
  final tmp = await getTemporaryDirectory();
  final id = DateTime.now().millisecondsSinceEpoch;
  // 필름 화소에 맞춰 작게(옛 디카 영상 느낌), 최대 720.
  final w = _even((f.res * 0.6).clamp(480, 720));
  final h = _even(w / aspect);
  final out = '${tmp.path}/DICA_$id.mp4';
  try {
    final (cube, png) = await compute(_prepare, _Prep(f, w, h, stamp ? stampText(time) : ''));
    final cubeFile = File('${tmp.path}/film_$id.cube')..writeAsStringSync(cube);
    final pngFile = png == null ? null : (File('${tmp.path}/stamp_$id.png')..writeAsBytesSync(png));
    final chain = <String>[
      if (mirror) 'hflip',
      "crop='min(iw,ih*$aspect)':'min(ih,iw/$aspect)'",
      'scale=$w:$h:flags=area',
      'setsar=1',
      'lut3d=file=${cubeFile.path}',
      if (f.soft > 0) 'gblur=sigma=${(f.soft * 1.2).toStringAsFixed(2)}',
      if (f.vignette > 0) 'vignette=angle=${(0.2 + f.vignette * 1.2).toStringAsFixed(3)}',
      if (f.grain > 0) 'noise=alls=${(f.grain * 200).round()}:allf=t',
    ].join(',');
    final graph = pngFile == null ? '[0:v]$chain,format=yuv420p[o]' : '[0:v]$chain[v];[v][1:v]overlay=0:0,format=yuv420p[o]';
    final args = <String>[
      '-y',
      '-i', rawPath,
      if (pngFile != null) ...['-i', pngFile.path],
      '-filter_complex', graph,
      '-map', '[o]',
      '-map', '0:a?',
      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '21',
      '-c:a', 'aac', '-b:a', '128k',
      '-movflags', '+faststart',
      out,
    ];
    final session = await FFmpegKit.executeWithArguments(args);
    final ok = ReturnCode.isSuccess(await session.getReturnCode());
    try {
      cubeFile.deleteSync();
      pngFile?.deleteSync();
    } catch (_) {}
    if (ok && File(out).existsSync()) {
      await _toGallery(out);
      _clean([out, rawPath]);
      return VideoResult.film;
    }
    debugPrint('ffmpeg 실패: ${await session.getAllLogsAsString()}');
  } catch (e) {
    debugPrint('동영상 현상 실패: $e');
  }
  try {
    await _toGallery(rawPath);
    _clean([rawPath]);
    return VideoResult.raw;
  } catch (_) {
    return VideoResult.failed;
  }
}

Future<void> _toGallery(String path) async {
  if (!await Gal.hasPermission(toAlbum: true)) await Gal.requestPermission(toAlbum: true);
  await Gal.putVideo(path, album: '디카');
}

void _clean(List<String> paths) {
  for (final p in paths) {
    try {
      File(p).deleteSync();
    } catch (_) {}
  }
}
