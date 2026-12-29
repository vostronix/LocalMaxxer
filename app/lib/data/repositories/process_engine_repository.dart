import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:emberaide/barrel.dart';

/// Talks to `emberaide-engine serve` over its standard input and output. Each
/// message is a 4 byte little-endian length followed by JSON.
final class ProcessEngineRepository implements EngineRepository {
  ProcessEngineRepository(this._paths);

  static const _maxFrame = 16 * 1024 * 1024;
  static const _maxRestarts = 5;

  final AppPaths _paths;
  final _messages = StreamController<EngineMessage>.broadcast();
  final _statuses = StreamController<EngineProcessStatus>.broadcast();
  final _pending = <String, _Request>{};

  Process? _process;
  Timer? _restartTimer;
  var _environment = <String, String>{};
  var _restarts = 0;
  var _requestCount = 0;

  @override
  Stream<EngineMessage> get messages => _messages.stream;

  @override
  Stream<EngineProcessStatus> get statuses => _statuses.stream;

  @override
  Future<void> start({
    required String modelsDir,
    required bool isMaxSpeed,
  }) async {
    await stop();
    _environment = {
      'EMBERAIDE_MODELS': modelsDir,
      if (isMaxSpeed) 'EMBERAIDE_ALLCORES': '1' else 'EMBERAIDE_NOPIPE': '1',
    };
    _restarts = 0;
    await _launch();
  }

  Future<void> _launch() async {
    final path = _paths.findEngine();
    if (path == null) {
      return _statuses.add(
        const EngineProcessStatus(
          isRunning: false,
          error:
              'The engine was not found. Build it with `cargo build '
              '--release` in engine/, or set EMBERAIDE_ENGINE to its path.',
        ),
      );
    }
    final Process process;
    try {
      process = await Process.start(path, [
        'serve',
        '--parent-pid',
        '$pid',
      ], environment: _environment);
    } on ProcessException catch (error) {
      return _statuses.add(
        EngineProcessStatus(isRunning: false, error: error.message),
      );
    }
    _process = process;
    final frames = FrameReader(maxLength: _maxFrame);
    process.stdout.listen((chunk) {
      try {
        frames.add(chunk).forEach(_receive);
      } on FormatException catch (error) {
        debugPrint('engine: ${error.message}; restarting it');
        process.kill();
      }
    });
    process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) => debugPrint('engine: $line'));
    // Writing to an engine that just died fails here; `exitCode` handles it.
    unawaited(process.stdin.done.catchError((Object _) {}));
    unawaited(process.exitCode.then((code) => _exited(process, code)));
    _statuses.add(const EngineProcessStatus(isRunning: true));
  }

  void _exited(Process process, int code) {
    // A process that was stopped on purpose is not `_process` anymore.
    if (_process != process) return;
    _process = null;
    final error = 'The engine stopped (code $code).';
    _failAll(error);
    _statuses.add(EngineProcessStatus(isRunning: false, error: error));
    if (_restarts >= _maxRestarts) return;
    _restarts++;
    _restartTimer = Timer(Duration(milliseconds: 400 * _restarts), _launch);
  }

  void _receive(Map<String, Object?> json) {
    final message = EngineMessage(json);
    final request = _pending[message.id];
    if (request != null) {
      if (message.type == request.answer) {
        _pending.remove(message.id);
        request.completer.complete(message);
      } else if (message.type == 'error') {
        _pending.remove(message.id);
        request.completer.completeError(
          EngineException(message.text('message')),
        );
      } else {
        request.onProgress?.call(message);
      }
    }
    _messages.add(message);
  }

  void _failAll(String error) {
    final requests = _pending.values.toList();
    _pending.clear();
    for (final request in requests) {
      request.completer.completeError(EngineException(error));
    }
  }

  @override
  bool send(Map<String, Object?> message) {
    final process = _process;
    if (process == null) return false;
    final body = utf8.encode(jsonEncode(message));
    if (body.length > _maxFrame) return false;
    final head = ByteData(4)..setUint32(0, body.length, Endian.little);
    process.stdin
      ..add(head.buffer.asUint8List())
      ..add(body);
    return true;
  }

  @override
  Future<EngineMessage> request(
    Map<String, Object?> message, {
    required String answer,
    void Function(EngineMessage message)? onProgress,
    Duration timeout = const Duration(minutes: 2),
  }) {
    final id = 'r${_requestCount++}';
    final request = _Request(answer, onProgress);
    _pending[id] = request;
    if (!send({...message, 'id': id})) {
      _pending.remove(id);
      throw const EngineException('The engine is not running.');
    }
    return request.completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(id);
        throw const EngineException('The engine did not answer in time.');
      },
    );
  }

  @override
  Future<void> stop() async {
    _restartTimer?.cancel();
    final process = _process;
    if (process == null) return;
    send({'type': 'shutdown'});
    _process = null;
    _failAll('The engine was stopped.');
    unawaited(process.stdin.close().catchError((Object _) {}));
    await process.exitCode.timeout(
      const Duration(milliseconds: 800),
      onTimeout: () {
        process.kill();
        return -1;
      },
    );
  }
}

final class _Request {
  _Request(this.answer, this.onProgress);

  final String answer;
  final void Function(EngineMessage message)? onProgress;
  final completer = Completer<EngineMessage>();
}

/// Cuts a byte stream into the JSON messages of the engine.
final class FrameReader {
  FrameReader({required this.maxLength});

  final int maxLength;
  final _buffer = BytesBuilder(copy: false);

  /// How many bytes are needed before the next message can be complete.
  var _needed = 4;

  List<Map<String, Object?>> add(List<int> chunk) {
    _buffer.add(chunk);
    if (_buffer.length < _needed) return const [];
    final bytes = _buffer.takeBytes();
    final messages = <Map<String, Object?>>[];
    var offset = 0;
    _needed = 4;
    while (bytes.length - offset >= 4) {
      final length = ByteData.sublistView(
        bytes,
        offset,
      ).getUint32(0, Endian.little);
      if (length > maxLength) throw const FormatException('oversized message');
      if (bytes.length - offset < 4 + length) {
        _needed = 4 + length;
        break;
      }
      final body = Uint8List.sublistView(
        bytes,
        offset + 4,
        offset + 4 + length,
      );
      messages.add((jsonDecode(utf8.decode(body)) as Map).cast());
      offset += 4 + length;
    }
    if (offset < bytes.length) _buffer.add(bytes.sublist(offset));
    return messages;
  }
}
