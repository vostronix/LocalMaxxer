import 'dart:io';

import 'package:path/path.dart' as p;

/// Where the app keeps its files, for each desktop system.
final class AppPaths {
  AppPaths({String? profileDir, this._enginePath})
    : profileDir = profileDir ?? _findProfile();

  /// Separate from the Electron app's profile, so that neither app can damage
  /// the chats of the other. `LMX_FLUTTER_PROFILE` overrides it.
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

  static String _findProfile() {
    final custom = _env['LMX_FLUTTER_PROFILE'];
    return custom == null || custom.isEmpty
        ? p.join(_dataRoot, 'LocalMaxxer-flutter')
        : p.absolute(custom);
  }

  /// The model folder of the installed Electron app, so models are only
  /// downloaded once.
  String get modelsDir {
    final custom = _env['LMX_MODELS'];
    return custom == null || custom.isEmpty
        ? p.join(_dataRoot, 'LocalMaxxer', 'models')
        : p.absolute(custom);
  }

  String get downloaderDir => p.join(profileDir, 'downloader');
  String get skillsDir => p.join(profileDir, 'skills');
  String get workspaceDir => p.join(home, 'LocalMaxxer', 'Workspace');
  String get imagesDir => p.join(home, 'LocalMaxxer', 'Images');

  /// The engine next to the app, or the one built in this repository.
  String? findEngine() {
    final custom = _enginePath ?? _env['LMX_ENGINE'];
    if (custom != null && custom.isNotEmpty) {
      return File(custom).existsSync() ? p.absolute(custom) : null;
    }
    final name = Platform.isWindows ? 'lmx-engine.exe' : 'lmx-engine';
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
