import 'dart:io';
import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

Future<Directory> photoDir() async {
  final d = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
  if (!d.existsSync()) d.createSync(recursive: true);
  return d;
}

Future<List<File>> listPhotos() async {
  final Directory d;
  try {
    d = await photoDir();
  } catch (_) {
    return [];
  }
  final files = d.listSync().whereType<File>().where((f) => f.path.endsWith('.jpg') || f.path.endsWith('.gif')).toList();
  files.sort((a, b) => b.path.compareTo(a.path));
  return files;
}

/// 앱 안에 저장하고 갤러리 "디카" 앨범에도. 갤러리 저장에 실패하면 false.
Future<(File, bool)> savePhoto(Uint8List bytes, {String ext = 'jpg'}) async {
  final dir = await photoDir();
  final file = File('${dir.path}/DICA_${DateTime.now().millisecondsSinceEpoch}.$ext');
  await file.writeAsBytes(bytes);
  try {
    if (!await Gal.hasPermission(toAlbum: true)) await Gal.requestPermission(toAlbum: true);
    await Gal.putImage(file.path, album: '디카');
    return (file, true);
  } catch (_) {
    return (file, false);
  }
}
