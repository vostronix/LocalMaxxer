import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:emberaide/barrel.dart';

/// Serves `/v1/models` and `/v1/chat/completions` over HTTP. Every request
/// needs the key.
final class HttpApiRepository implements ApiRepository {
  _ApiServer? _server;

  static final _virtualNetworks = RegExp(
    '^(docker|br-|virbr|veth|vmnet|vEthernet|podman|cni)',
    caseSensitive: false,
  );

  @override
  Future<ApiServerStatus> start({
    required int port,
    required String key,
    required bool isOpenToNetwork,
    required ApiHandler handler,
  }) async {
    await stop();
    final HttpServer server;
    try {
      server = await HttpServer.bind(
        isOpenToNetwork
            ? InternetAddress.anyIPv4
            : InternetAddress.loopbackIPv4,
        port,
      );
    } on SocketException catch (error) {
      // "Address in use" on Linux, macOS and Windows.
      final isTaken = const {98, 48, 10048}.contains(error.osError?.errorCode);
      return ApiServerStatus(
        error: isTaken
            ? 'Port $port is already used by another program. Pick another '
                  'port.'
            : 'The server could not start: '
                  '${error.osError?.message ?? error.message}',
      );
    }
    _server = _ApiServer(server, key, handler);
    return ApiServerStatus(
      isRunning: true,
      urls: [
        for (final host in [
          '127.0.0.1',
          if (isOpenToNetwork) ...await _networkAddresses(),
        ])
          'http://$host:${server.port}/v1',
      ],
    );
  }

  static Future<List<String>> _networkAddresses() async => [
    for (final network in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    ))
      if (!_virtualNetworks.hasMatch(network.name))
        for (final address in network.addresses) address.address,
  ];

  @override
  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close();
  }

  @override
  String createKey() {
    final random = Random.secure();
    final bytes = [for (var i = 0; i < 32; i++) random.nextInt(256)];
    return 'emberaide-${base64Url.encode(bytes).replaceAll('=', '')}';
  }
}

final class _ApiServer {
  _ApiServer(this._server, String key, this._handler)
    : _authorization = utf8.encode('Bearer $key') {
    _server.listen((request) => unawaited(_handle(request)));
  }

  static const _maxBody = 32 << 20;

  final HttpServer _server;
  final List<int> _authorization;
  final ApiHandler _handler;
  final _replies = <_ReplyWriter>{};

  Future<void> close() async {
    for (final reply in [..._replies]) {
      reply.close();
    }
    await _server.close(force: true);
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      if (request.method == 'OPTIONS') return await _preflight(request);
      if (!_isAllowed(request)) {
        throw const ApiException(
          401,
          'Wrong or missing API key. Copy it from the settings of '
          'Emberaide and send it as "Authorization: Bearer ...".',
          code: 'invalid_api_key',
        );
      }
      final path = request.uri.path.replaceFirst(RegExp(r'/+$'), '');
      switch ((request.method, path.replaceFirst(RegExp('^/v1(?=/)'), ''))) {
        case ('GET', '/models'):
          await _send(request, 200, {
            'object': 'list',
            'data': [for (final id in _handler.apiModels) _model(id)],
          });
        case ('GET', final path) when path.startsWith('/models/'):
          final id = Uri.decodeComponent(path.substring(8));
          await _send(request, 200, _model(_handler.pickApiModel(id)));
        case ('POST', '/chat/completions'):
          await _chat(request);
        case (_, '/chat/completions'):
          throw const ApiException(405, 'Use POST for this address.');
        default:
          throw ApiException(
            404,
            'Emberaide has no ${request.method} ${request.uri.path}. It '
            'offers /v1/models and /v1/chat/completions.',
            code: 'unknown_url',
          );
      }
    } on ApiException catch (error) {
      await _send(request, error.status, _errorBody(error));
    } on IOException {
      // The other program went away.
    } on Object catch (error) {
      await _send(request, 500, _errorBody(ApiException(500, '$error')));
    }
  }

  /// Takes the same time for every wrong key.
  bool _isAllowed(HttpRequest request) {
    final given = utf8.encode(
      request.headers.value(HttpHeaders.authorizationHeader) ?? '',
    );
    var difference = given.length ^ _authorization.length;
    for (var i = 0; i < _authorization.length; i++) {
      difference |= _authorization[i] ^ (i < given.length ? given[i] : 0);
    }
    return difference == 0;
  }

  /// Web pages ask this before they send the real request.
  Future<void> _preflight(HttpRequest request) async {
    request.response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set(
        'Access-Control-Allow-Headers',
        request.headers.value('Access-Control-Request-Headers') ??
            'authorization, content-type',
      )
      ..set('Access-Control-Max-Age', '600');
    request.response.statusCode = 204;
    await request.response.close();
  }

  static Future<void> _send(
    HttpRequest request,
    int status,
    Map<String, Object?> body,
  ) async {
    try {
      final response = request.response..statusCode = status;
      response.headers
        ..contentType = ContentType.json
        ..set('Access-Control-Allow-Origin', '*');
      // The rest of a body that is too large is not read.
      if (status == 413) response.persistentConnection = false;
      response.write(jsonEncode(body));
      await response.close();
    } on Object {
      // The other program went away, or it already has its reply.
    }
  }

  Future<Map<String, Object?>> _readBody(HttpRequest request) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in request) {
      bytes.add(chunk);
      if (bytes.length > _maxBody) {
        throw const ApiException(413, 'The request is larger than 32 MB.');
      }
    }
    try {
      if (jsonDecode(utf8.decode(bytes.takeBytes())) case final Map body) {
        return body.cast();
      }
    } on FormatException {
      throw const ApiException.badRequest(
        'The request body is not valid JSON.',
      );
    }
    throw const ApiException.badRequest(
      'The request body has to be a JSON object.',
    );
  }

  Future<void> _chat(HttpRequest request) async {
    final chat = OpenAiRequest.fromJson(await _readBody(request));
    final model = _handler.pickApiModel(chat.request.model);
    final random = Random.secure();
    final id = [
      for (var i = 0; i < 12; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    // Only the bare socket tells when the other program goes away, so that
    // the engine doesn't write answers nobody reads.
    final socket = await request.response.detachSocket(writeHeaders: false);
    final reply = _ReplyWriter(
      socket,
      OpenAiReply(id: 'chatcmpl-$id', model: model, request: chat),
    );
    _replies.add(reply);
    reply.start(
      _handler.answerApi(chat.request, model: model),
      onClosed: () => _replies.remove(reply),
    );
  }

  static Map<String, Object?> _model(String id) => {
    'id': id,
    'object': 'model',
    'created': 0,
    'owned_by': 'emberaide',
  };
}

Map<String, Object?> _errorBody(ApiException error) => {
  'error': {
    'message': error.message,
    'type': switch (error.status) {
      401 => 'authentication_error',
      429 => 'rate_limit_error',
      >= 500 => 'server_error',
      _ => 'invalid_request_error',
    },
    'param': error.param,
    'code': error.code,
  },
};

/// Writes one chat reply to its socket, all at once or as server-sent events.
final class _ReplyWriter {
  _ReplyWriter(this._socket, this._reply);

  /// Keeps connections open while the model loads or other requests go first.
  static const _pingTime = Duration(seconds: 10);

  final Socket _socket;
  final OpenAiReply _reply;
  late final void Function() _onClosed;
  StreamSubscription<EngineMessage>? _messages;
  Timer? _pings;
  var _hasHead = false;
  var _isClosed = false;

  bool get _isStreaming => _reply.request.isStreaming;

  void start(
    Stream<EngineMessage> messages, {
    required void Function() onClosed,
  }) {
    _onClosed = onClosed;
    _socket.listen(null, onError: (Object _) => close(), onDone: close);
    unawaited(_socket.done.then((_) {}, onError: (Object _) => close()));
    _messages = messages.listen(_add, onError: _fail);
    if (_isStreaming) {
      _pings = Timer.periodic(_pingTime, (_) {
        _writeEvents(_reply.open());
        _write(': waiting\n\n');
      });
    }
  }

  void _add(EngineMessage message) {
    if (_isClosed) return;
    final chunks = _reply.add(message);
    if (_isStreaming) _writeEvents(chunks);
    if (message.type == 'done') {
      _finish(message);
    } else if (_reply.isStopped) {
      _finish(_reply.stoppedMessage);
    }
  }

  void _finish(EngineMessage done) {
    if (_isStreaming) {
      _writeEvents(_reply.finishStream(done));
      _write('data: [DONE]\n\n');
    } else {
      _writeJson(200, _reply.finish(done));
    }
    _end();
  }

  void _fail(Object error) {
    if (_isClosed) return;
    final problem = error is ApiException ? error : ApiException(500, '$error');
    if (_hasHead) {
      _writeEvents([_errorBody(problem)]);
    } else {
      _writeJson(problem.status, _errorBody(problem));
    }
    _end();
  }

  void _writeEvents(List<Map<String, Object?>> events) {
    if (events.isEmpty) return;
    if (!_hasHead) {
      _writeHead(200, {
        'Content-Type': 'text/event-stream; charset=utf-8',
        'Cache-Control': 'no-cache',
        'X-Accel-Buffering': 'no',
      });
    }
    for (final event in events) {
      _write('data: ${jsonEncode(event)}\n\n');
    }
  }

  void _writeJson(int status, Map<String, Object?> json) {
    final body = jsonEncode(json);
    _writeHead(status, {
      'Content-Type': 'application/json; charset=utf-8',
      'Content-Length': '${utf8.encode(body).length}',
    });
    _write(body);
  }

  void _writeHead(int status, Map<String, String> headers) {
    _hasHead = true;
    final lines = [
      'HTTP/1.1 $status ${status == 200 ? 'OK' : 'Error'}',
      for (final MapEntry(:key, :value) in headers.entries) '$key: $value',
      'Access-Control-Allow-Origin: *',
      'Connection: close',
    ];
    _write('${lines.join('\r\n')}\r\n\r\n');
  }

  void _write(String text) {
    if (!_isClosed) _socket.add(utf8.encode(text));
  }

  /// Closes the connection after everything was sent.
  void _end() {
    _stop();
    unawaited(
      _socket
          .close()
          .then((_) {}, onError: (Object _) {})
          .whenComplete(_socket.destroy),
    );
  }

  void close() {
    if (_isClosed) return;
    _stop();
    _socket.destroy();
  }

  void _stop() {
    _isClosed = true;
    _pings?.cancel();
    unawaited(_messages?.cancel());
    _onClosed();
  }
}
