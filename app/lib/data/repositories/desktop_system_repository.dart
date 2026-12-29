import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:emberaide/barrel.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

final class DesktopSystemRepository implements SystemRepository {
  DesktopSystemRepository(this._paths);

  static const _maxImageBytes = 25 << 20;
  static const _maxTextBytes = 8 << 20;
  static const _imageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
    '.bmp',
  };

  /// The vision encoder works on tiles of this many pixels.
  static const _tile = 32;
  static const _minTiles = 64;
  static const _maxTiles = 512;

  final AppPaths _paths;

  @override
  Future<String?> pickFolder({String? initial}) =>
      getDirectoryPath(initialDirectory: initial);

  @override
  Future<List<String>> pickFiles() async => [
    for (final file in await openFiles()) file.path,
  ];

  @override
  Future<List<String>> pickSkillFiles() async {
    const types = XTypeGroup(
      label: 'Markdown',
      extensions: ['md', 'markdown', 'mdx', 'txt'],
      uniformTypeIdentifiers: ['public.text'],
    );
    final files = await openFiles(acceptedTypeGroups: [types]);
    return [for (final file in files) file.path];
  }

  @override
  Future<Attachment> readAttachment(String path) async {
    final stat = await File(path).stat();
    final id =
        '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
        '${Random().nextInt(1 << 32).toRadixString(36)}';
    Attachment build(AttachmentKind kind, {String? text, String? error}) =>
        Attachment(
          id: id,
          name: p.basename(path),
          path: path,
          kind: kind,
          bytes: stat.size,
          text: text,
          error: error,
        );

    if (stat.type != FileSystemEntityType.file) {
      return build(.other, error: 'Only files can be attached');
    }
    if (_imageExtensions.contains(p.extension(path).toLowerCase())) {
      return build(
        .image,
        error: stat.size > _maxImageBytes ? 'Larger than 25 MB' : null,
      );
    }
    if (stat.size > _maxTextBytes) return build(.other);
    try {
      final bytes = await File(path).readAsBytes();
      if (bytes.contains(0)) return build(.other);
      final text = utf8.decode(bytes).replaceAll('\r\n', '\n');
      return build(.text, text: text);
    } on FormatException {
      return build(.other);
    } on FileSystemException {
      return build(.other, error: 'Could not be read');
    }
  }

  @override
  Future<Picture?> readPicture(Attachment attachment) async {
    try {
      final bytes = await File(attachment.path).readAsBytes();
      return await _decode(bytes, attachment.id);
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<Picture?> decodePicture(Uint8List bytes) =>
      _decode(bytes, 'api-${sha256.convert(bytes)}');

  Future<Picture?> _decode(Uint8List bytes, String key) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) {
          final (w, h) = fitTiles(width, height);
          return ui.TargetImageSize(width: w, height: h);
        },
      );
      final image = (await codec.getNextFrame()).image;
      final width = image.width;
      final height = image.height;
      final rgba = (await image.toByteData())!.buffer.asUint8List();
      image.dispose();
      codec.dispose();
      final rgb = Uint8List(width * height * 3);
      for (var from = 0, to = 0; from < rgba.length; from += 4) {
        // Pixels are premultiplied, so this puts them on a white background.
        final white = 255 - rgba[from + 3];
        rgb[to++] = min(255, rgba[from] + white);
        rgb[to++] = min(255, rgba[from + 1] + white);
        rgb[to++] = min(255, rgba[from + 2] + white);
      }
      return Picture(
        key: key,
        width: width,
        height: height,
        rgbBase64: base64Encode(rgb),
      );
    } on Object {
      return null; // Not an image after all.
    }
  }

  /// The size closest to [width] × [height] that is made of whole tiles.
  static (int, int) fitTiles(int width, int height) {
    const tileArea = _tile * _tile;
    final area = width * height;
    final goal = area.clamp(_minTiles * tileArea, _maxTiles * tileArea);
    final scale = sqrt(goal / area);
    int tiles(int side) =>
        (side * scale / _tile).round().clamp(1, _maxTiles).toInt();
    var columns = tiles(width);
    var rows = tiles(height);
    while (columns * rows > _maxTiles) {
      if (columns >= rows) {
        columns--;
      } else {
        rows--;
      }
    }
    return (columns * _tile, rows * _tile);
  }

  @override
  Future<String> newImagePath(String prompt) async {
    final dir = Directory(_paths.imagesDir);
    await dir.create(recursive: true);
    final slug = prompt
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final name = slug.isEmpty
        ? 'image'
        : slug.substring(0, min(40, slug.length));
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    return p.join(dir.path, '$name-$stamp.png');
  }

  @override
  Future<String> prepareWorkspace(String? folder) async {
    final dir = Directory(folder ?? _paths.workspaceDir);
    await dir.create(recursive: true);
    return dir.path;
  }

  @override
  Future<String> prepareLatentPath(String imagePath) async {
    final dir = Directory(p.join(_paths.profileDir, 'image-latents'));
    await dir.create(recursive: true);
    return p.join(dir.path, '${p.basenameWithoutExtension(imagePath)}.lat');
  }

  @override
  Future<bool> fileExists(String path) => File(path).exists();

  @override
  Future<void> deleteFile(String path) async {
    try {
      await File(path).delete();
    } on PathNotFoundException {
      return;
    }
  }

  @override
  Future<void> openPath(String path) => launchUrl(Uri.file(path));

  @override
  Future<void> openLink(String url) async {
    final uri = Uri.tryParse(url);
    // Links come from the AI, so nothing but web pages is opened.
    if (uri == null || !const {'http', 'https'}.contains(uri.scheme)) return;
    await launchUrl(uri);
  }

  @override
  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}
