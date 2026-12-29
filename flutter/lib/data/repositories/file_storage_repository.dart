import 'dart:convert';
import 'dart:io';

import 'package:local_maxxer/barrel.dart';
import 'package:path/path.dart' as p;

/// Keeps everything as JSON files in the app's profile folder.
final class FileStorageRepository implements StorageRepository {
  FileStorageRepository(this._paths);

  final AppPaths _paths;

  /// Writes to the same file wait for each other.
  final _writes = <String, Future<void>>{};

  File _file(String name) => File(p.join(_paths.profileDir, '$name.json'));

  Future<Object?> _read(String name) async {
    final file = _file(name);
    final String text;
    try {
      text = await file.readAsString();
    } on PathNotFoundException {
      return null;
    }
    try {
      return jsonDecode(text);
    } on FormatException {
      // Keep a damaged file instead of overwriting it with an empty one.
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await file.rename('${file.path}.damaged-$stamp');
      return null;
    }
  }

  Future<void> _write(String name, Object? json) {
    final text = jsonEncode(json);
    final previous = _writes[name] ?? Future.value();
    return _writes[name] = previous.catchError((Object _) {}).then((_) async {
      final file = _file(name);
      await file.parent.create(recursive: true);
      final fresh = File('${file.path}.new');
      await fresh.writeAsString(text, flush: true);
      await fresh.rename(file.path);
    });
  }

  Future<List<T>> _readList<T>(
    String name,
    T Function(Map<String, Object?> json) parse,
  ) async => [
    if (await _read(name) case final List items)
      for (final item in items) parse((item as Map).cast()),
  ];

  @override
  Future<AppSettings> loadSettings() async => switch (await _read('settings')) {
    final Map json => AppSettings.fromJson(json.cast()),
    _ => const AppSettings(),
  };

  @override
  Future<void> saveSettings(AppSettings settings) =>
      _write('settings', settings.toJson());

  @override
  Future<List<Chat>> loadChats() => _readList('chats', Chat.fromJson);

  @override
  Future<void> saveChats(List<Chat> chats) =>
      _write('chats', [for (final chat in chats) chat.toJson()]);

  @override
  Future<List<Job>> loadJobs() => _readList('jobs', Job.fromJson);

  @override
  Future<void> saveJobs(List<Job> jobs) =>
      _write('jobs', [for (final job in jobs) job.toJson()]);

  @override
  Future<List<GeneratedImage>> loadImages() async => [
    for (final image in await _readList('images', GeneratedImage.fromJson))
      if (File(image.path).existsSync()) image,
  ];

  @override
  Future<void> saveImages(List<GeneratedImage> images) =>
      _write('images', [for (final image in images) image.toJson()]);
}
