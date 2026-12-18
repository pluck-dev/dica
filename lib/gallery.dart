import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'store.dart';
import 'ui.dart';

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
      backgroundColor: kPaper,
      appBar: AppBar(
        backgroundColor: kPaper,
        surfaceTintColor: Colors.transparent,
        foregroundColor: kInk,
        title: Text('${_i + 1} / ${_files.length}', style: mono(16, bold: true)),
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
            child: Text(_confirmDelete ? '한 번 더 누르면 지워요' : '지우기', style: mono(13, color: const Color(0xFFD9453B))),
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
          child: Text('갤러리 "디카" 앨범에도 저장돼요. 여기서 지워도 갤러리 사진은 남아요.', textAlign: TextAlign.center, style: mono(11, color: kMute)),
        ),
      ),
    );
  }
}
