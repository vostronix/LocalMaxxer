import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:local_maxxer/barrel.dart';
import 'package:path/path.dart' as p;

/// Downloads models with a detached copy of the engine, like the Electron app
/// does. The two sides talk through files next to the job file.
final class HelperModelRepository implements ModelRepository {
  HelperModelRepository(this._paths);

  static const _pollInterval = Duration(milliseconds: 500);
  static const _silence = Duration(seconds: 15);
  static const _stopTimeout = Duration(seconds: 12);
  static const _blockBytes = 4 << 20;
  static const _reserveBytes = 1000000000;
  static const _maxTries = 3;
  static const _stoppedText =
      'The download stopped by itself. Try again to go '
      'on where it left off.';

  final AppPaths _paths;
  final _changes = StreamController<DownloadState>.broadcast();
  final _running = <String, _RunningDownload>{};
  Timer? _timer;
  var _isPolling = false;
  late String _modelsDir = _paths.modelsDir;

  @override
  Stream<DownloadState> get changes => _changes.stream;

  @override
  String get defaultDir => _paths.modelsDir;

  String _dirOf(ModelVariant variant) =>
      p.join(_modelsDir, variant.model, variant.dir);

  String _jobOf(ModelVariant variant) =>
      p.join(_paths.downloaderDir, '${variant.model}__${variant.id}.json');

  @override
  Future<List<DownloadState>> open(String modelsDir) async {
    _modelsDir = modelsDir;
    return [
      for (final variant in modelCatalog)
        if (File(_jobOf(variant)).existsSync() || _running[variant.key] != null)
          await _resume(variant)
        else
          await _scan(variant),
    ];
  }

  /// Follows a download that was running when the app was closed.
  Future<DownloadState> _resume(ModelVariant variant) async {
    if (_running[variant.key] case final running?) return running.state;
    final report = await _readReport(variant);
    if (report != null && report.status.isOver) {
      await _clearJob(variant);
      return _scan(variant);
    }
    final running = _follow(await _scan(variant));
    // Its reports stop when it isn't running anymore; [_poll] then relaunches.
    running.heardAt = DateTime.now();
    return running.state;
  }

  Future<DownloadState> _scan(ModelVariant variant) async {
    final verified = <String>{};
    try {
      final manifest = jsonDecode(
        (await File(
          p.join(_dirOf(variant), 'manifest.json'),
        ).readAsString()).replaceFirst('\uFEFF', ''),
      );
      for (final file in (manifest as Map)['files'] as List) {
        verified.add('${file['file']}|${file['bytes']}|${file['sha256']}');
      }
    } on Object {
      // No readable manifest: nothing has been verified yet.
    }
    var done = 0;
    var isComplete = true;
    for (final file in variant.files) {
      final target = File(p.join(_dirOf(variant), file.name));
      if (verified.contains('${file.name}|${file.bytes}|${file.sha256}') &&
          await _sizeOf(target) == file.bytes) {
        done += file.bytes;
      } else {
        isComplete = false;
        done += await _partialBytes(target.path, file.bytes);
      }
    }
    return DownloadState(
      variant: variant,
      doneBytes: done,
      status: isComplete
          ? .done
          : done > 0
          ? .paused
          : .missing,
    );
  }

  Future<int> _sizeOf(File file) async {
    final stat = await file.stat();
    return stat.type == FileSystemEntityType.notFound ? -1 : stat.size;
  }

  /// The `.part.sums` file has 16 bytes for each block; all zero means the
  /// block is still missing.
  Future<int> _partialBytes(String path, int bytes) async {
    final size = await _sizeOf(File('$path.part'));
    if (size <= 0) return 0;
    final Uint8List sums;
    try {
      sums = await File('$path.part.sums').readAsBytes();
    } on FileSystemException {
      return size.clamp(0, bytes);
    }
    var done = 0;
    for (var i = 0; i * 16 + 16 <= sums.length; i++) {
      if (sums.skip(i * 16).take(16).any((byte) => byte != 0)) {
        done += (bytes - i * _blockBytes).clamp(0, _blockBytes);
      }
    }
    return done.clamp(0, bytes);
  }

  @override
  Future<void> download(ModelVariant variant) async {
    if (_running.containsKey(variant.key)) return;
    final state = await _scan(variant);
    if (_running.containsKey(variant.key)) return;
    if (state.isDone) return _changes.add(state);
    final running = _follow(state);
    _changes.add(running.state);
    final dir = Directory(_dirOf(variant));
    try {
      await dir.create(recursive: true);
      final needed =
          variant.totalBytes -
          state.doneBytes +
          variant.spareBytes +
          _reserveBytes;
      final free = await _freeBytes(dir.path);
      if (free != null && free < needed) {
        return await _finish(
          running,
          error:
              'Not enough disk space. This needs ${_gb(needed)} free and '
              'the drive has ${_gb(free)}.',
        );
      }
      await Directory(_paths.downloaderDir).create(recursive: true);
      await _clearJob(variant);
      final job = File('${_jobOf(variant)}.new');
      await job.writeAsString(jsonEncode(_jobJson(variant)));
      await job.rename(_jobOf(variant));
      await _launch(running);
    } on FileSystemException {
      await _finish(
        running,
        error:
            'LocalMaxxer could not write to ${dir.path}. Choose another '
            'model folder in the settings, then try again.',
      );
    } on Object catch (error) {
      await _finish(running, error: '$error');
    }
  }

  Map<String, Object?> _jobJson(ModelVariant variant) => {
    'model': variant.model,
    'variant': variant.id,
    'dir': _dirOf(variant),
    'repo': variant.repo,
    'revision': variant.revision,
    'after': variant.after,
    'app': '',
    'recheck': false,
    'files': [
      for (final file in variant.files)
        {
          'name': file.name,
          'url':
              file.url ??
              'https://huggingface.co/${variant.repo}/resolve/'
                  '${variant.revision}/'
                  '${file.path.split('/').map(Uri.encodeComponent).join('/')}',
          'bytes': file.bytes,
          'sha256': file.sha256,
        },
    ],
  };

  String _gb(int bytes) => '${(bytes / 1e9).toStringAsFixed(1)} GB';

  /// `null` when the system doesn't tell.
  Future<int?> _freeBytes(String dir) async {
    if (Platform.isWindows) return null;
    try {
      final result = await Process.run('df', ['-Pk', dir]);
      final columns = '${result.stdout}'
          .trim()
          .split('\n')
          .last
          .split(RegExp(r'\s+'));
      return int.parse(columns[3]) * 1024;
    } on Object {
      return null;
    }
  }

  /// A copy of the engine, so updating the app doesn't stop a download.
  Future<String> _prepareHelper() async {
    final engine = _paths.findEngine();
    if (engine == null) throw const EngineException('The engine is missing.');
    final stat = await File(engine).stat();
    final version = stat.modified.millisecondsSinceEpoch.toRadixString(36);
    final suffix = Platform.isWindows ? '.exe' : '';
    final helper = File(
      p.join(_paths.downloaderDir, 'lmx-download-$version$suffix'),
    );
    if (await _sizeOf(helper) == stat.size) return helper.path;
    // Copying keeps the executable permission.
    final copy = await File(engine).copy('${helper.path}.new');
    await copy.rename(helper.path);
    return helper.path;
  }

  Future<void> _launch(_RunningDownload running) async {
    running.heardAt = DateTime.now();
    await Process.start(
      await _prepareHelper(),
      ['download', _jobOf(running.state.variant)],
      workingDirectory: _paths.downloaderDir,
      mode: ProcessStartMode.detached,
    );
  }

  _RunningDownload _follow(DownloadState state) {
    final running = _RunningDownload(
      DownloadState(
        variant: state.variant,
        doneBytes: state.doneBytes,
        status: .checking,
      ),
    );
    _running[state.variant.key] = running;
    _timer ??= Timer.periodic(_pollInterval, (_) => _poll());
    return running;
  }

  Future<void> _poll() async {
    if (_isPolling) return;
    _isPolling = true;
    try {
      for (final running in _running.values.toList()) {
        await _check(running);
      }
    } finally {
      _isPolling = false;
      if (_running.isEmpty) {
        _timer?.cancel();
        _timer = null;
      }
    }
  }

  Future<void> _check(_RunningDownload running) async {
    final variant = running.state.variant;
    final report = await _readReport(variant);
    final now = DateTime.now();
    if (report != null && report.beat != running.beat) {
      running
        ..beat = report.beat
        ..heardAt = now;
      if (report.status.isOver) {
        return _finish(
          running,
          error: report.status == .error ? report.error ?? _stoppedText : null,
        );
      }
      running.state = DownloadState(
        variant: variant,
        status: report.status,
        doneBytes: report.done,
        bytesPerSecond: report.speed,
        note: report.note,
      );
      return _changes.add(running.state);
    }
    if (running.stoppedAt case final stoppedAt?) {
      if (now.difference(stoppedAt) > _stopTimeout) await _finish(running);
      return;
    }
    if (now.difference(running.heardAt) < _silence) return;
    if (++running.tries > _maxTries) {
      return _finish(running, error: _stoppedText);
    }
    try {
      await _launch(running);
    } on Object {
      await _finish(running, error: _stoppedText);
    }
  }

  Future<void> _finish(_RunningDownload running, {String? error}) async {
    final variant = running.state.variant;
    _running.remove(variant.key);
    await _clearJob(variant);
    final state = await _scan(variant);
    _changes.add(
      error == null
          ? state
          : DownloadState(
              variant: variant,
              doneBytes: state.doneBytes,
              status: .error,
              error: error,
            ),
    );
    running.finished.complete();
  }

  Future<_Report?> _readReport(ModelVariant variant) async {
    try {
      final json = jsonDecode(
        await File('${_jobOf(variant)}.status').readAsString(),
      );
      return _Report((json as Map).cast());
    } on Object {
      return null; // Not there yet, or being written right now.
    }
  }

  Future<void> _clearJob(ModelVariant variant) async {
    for (final end in [
      '',
      '.status',
      '.stop',
      '.new',
      '.status.new',
      '.lock',
    ]) {
      await _delete('${_jobOf(variant)}$end');
    }
  }

  /// Whether the file is gone.
  Future<bool> _delete(String path) async {
    try {
      await File(path).delete();
      return true;
    } on PathNotFoundException {
      return true;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<void> pause(ModelVariant variant) async {
    final running = _running[variant.key];
    if (running == null || running.stoppedAt != null) return;
    running.stoppedAt = DateTime.now();
    await File('${_jobOf(variant)}.stop').writeAsString('');
  }

  @override
  Future<void> remove(ModelVariant variant) async {
    if (_running[variant.key] case final running?) {
      await pause(variant);
      await running.finished.future;
    }
    final dir = _dirOf(variant);
    final paths = [
      for (final file in variant.files)
        for (final end in [
          '',
          '.sums',
          '.sha',
          '.part',
          '.part.sums',
          '.part.sha',
        ])
          p.join(dir, '${file.name}$end'),
      for (final name in [
        'manifest.json',
        'manifest.json.tmp',
        'manifest.json.new',
      ])
        p.join(dir, name),
      ...await _filesMadeByEngine(variant),
    ];
    var isGone = true;
    for (final path in paths) {
      isGone = await _delete(path) && isGone;
    }
    if (isGone) {
      // Fails, as it should, when a folder still has other files.
      for (final folder in [p.join(dir, 'dense'), dir, p.dirname(dir)]) {
        try {
          await Directory(folder).delete();
        } on FileSystemException {
          continue;
        }
      }
      return _changes.add(await _scan(variant));
    }
    _changes.add(
      DownloadState(
        variant: variant,
        status: .error,
        error: 'Some files are still in use. Unload the model, then try again.',
      ),
    );
  }

  static final _madeByEngine = RegExp(
    r'^(?:start-[0-9a-f]+\.(?:bin|new|tmp)|expert-usage\.(?:bin|tmp|new)'
    r'|opening\.(?:bin|new|tmp))$',
  );

  Future<List<String>> _filesMadeByEngine(ModelVariant variant) async {
    final dir = Directory(_dirOf(variant));
    if (!dir.existsSync()) return const [];
    final hasDensePack = variant.files.any((f) => f.name == 'drafter.bin');
    final dense = Directory(p.join(dir.path, 'dense'));
    return [
      await for (final entity in dir.list())
        if (_madeByEngine.hasMatch(p.basename(entity.path))) entity.path,
      if (hasDensePack && dense.existsSync())
        await for (final entity in dense.list())
          if (entity is File) entity.path,
    ];
  }
}

final class _RunningDownload {
  _RunningDownload(this.state);

  DownloadState state;
  DateTime heardAt = DateTime.now();
  DateTime? stoppedAt;
  num beat = 0;
  int tries = 0;
  final finished = Completer<void>();
}

final class _Report {
  _Report(Map<String, Object?> json)
    : beat = json['beat']! as num,
      status = DownloadStatus.values.byName(json['status']! as String),
      done = (json['done'] as num?)?.toInt() ?? 0,
      speed = (json['speed'] as num?)?.toDouble() ?? 0,
      note = json['note'] as String?,
      error = json['error'] as String?;

  final num beat;
  final DownloadStatus status;
  final int done;
  final double speed;
  final String? note;
  final String? error;
}

extension on DownloadStatus {
  bool get isOver => switch (this) {
    .done || .paused || .error => true,
    _ => false,
  };
}
