import 'dart:io';

import 'package:path/path.dart' as p;

/// Where the app keeps its files, for each desktop system.
final class AppPaths {
  AppPaths({String? profileDir, this._enginePath})
    : profileDir = profileDir ?? _findProfile();

  /// `EMBERAIDE_PROFILE` overrides it.
  final String profileDir;
  final String? _enginePath;

  static final _env = Platform.environment;

  static String get home =>
      _env['HOME'] ?? _env['USERPROFILE'] ?? Directory.current.path;

  static String get _dataRoot {
    if (Platform.isWindows) {
      return _env['LOCALAPPDATA'] ?? p.join(home, 'AppData', 'Local');
    }
    if (Platform.isMacOS) return p.join(home, 'Library', 'Application Support');
    final xdg = _env['XDG_DATA_HOME'];
    return xdg == null || xdg.isEmpty ? p.join(home, '.local', 'share') : xdg;
  }

  /// [current], or the folder from the time when the app was called
  /// LocalMaxxer, if only that one has the [content]. So the chats, models and
  /// pictures from back then stay available.
  static String preferUsed(String current, String old, {String content = ''}) {
    bool isUsed(String dir) =>
        FileSystemEntity.typeSync(p.join(dir, content)) != .notFound;
    return !isUsed(current) && isUsed(old) ? old : current;
  }

  static String _findProfile() {
    final custom = _env['EMBERAIDE_PROFILE'];
    return custom == null || custom.isEmpty
        ? preferUsed(
            p.join(_dataRoot, 'Emberaide'),
            p.join(_dataRoot, 'LocalMaxxer-flutter'),
            content: 'settings.json',
          )
        : p.absolute(custom);
  }

  String get modelsDir {
    final custom = _env['EMBERAIDE_MODELS'];
    return custom == null || custom.isEmpty
        ? preferUsed(
            p.join(_dataRoot, 'Emberaide', 'models'),
            p.join(_dataRoot, 'LocalMaxxer', 'models'),
          )
        : p.absolute(custom);
  }

  static String get _userDir =>
      preferUsed(p.join(home, 'Emberaide'), p.join(home, 'LocalMaxxer'));

  String get downloaderDir => p.join(profileDir, 'downloader');
  String get skillsDir => p.join(profileDir, 'skills');
  String get workspaceDir => p.join(_userDir, 'Workspace');
  String get imagesDir => p.join(_userDir, 'Images');

  /// The engine next to the app, or the one built in this repository.
  String? findEngine() {
    final custom = _enginePath ?? _env['EMBERAIDE_ENGINE'];
    if (custom != null && custom.isNotEmpty) {
      return File(custom).existsSync() ? p.absolute(custom) : null;
    }
    final name = Platform.isWindows
        ? 'emberaide-engine.exe'
        : 'emberaide-engine';
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final bundled = [
      p.join(exeDir, 'engine', name),
      p.join(exeDir, '..', 'Resources', 'engine', name),
    ];
    for (final path in bundled) {
      if (File(path).existsSync()) return p.normalize(path);
    }
    for (final start in [exeDir, Directory.current.path]) {
      for (var dir = p.absolute(start); ; dir = p.dirname(dir)) {
        final path = p.join(dir, 'engine', 'target', 'release', name);
        if (File(path).existsSync()) return path;
        if (p.dirname(dir) == dir) break;
      }
    }
    return null;
  }
}
