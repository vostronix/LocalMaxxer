import 'dart:async';
import 'dart:typed_data';

import 'package:emberaide/barrel.dart';

/// Lets other programs use the chat models through the API server. They wait
/// in line, because the engine does one thing at a time.
base mixin ApiActions on EmberaideAppCore implements ApiHandler {
  static const _maxWaiting = 16;

  /// The requests that wait or are being answered.
  final _runs = <String, _ApiRun>{};
  Future<void> _lastTurn = Future.value();
  Future<void> _lastChange = Future.value();

  void setApiOn(bool isOn) => _changeApi(
    state.settings.copyWith(
      isApiOn: isOn,
      apiKey: state.settings.apiKey ?? apiRepository.createKey(),
    ),
  );

  void setApiOpen(bool isOpen) =>
      _changeApi(state.settings.copyWith(isApiOpen: isOpen));

  void setApiPort(int port) =>
      _changeApi(state.settings.copyWith(apiPort: port));

  void renewApiKey() =>
      _changeApi(state.settings.copyWith(apiKey: apiRepository.createKey()));

  void _changeApi(AppSettings settings) {
    updateSettings(settings);
    unawaited(applyApiSettings());
  }

  /// Starts or stops the server as the settings say.
  Future<void> applyApiSettings() =>
      _lastChange = _lastChange.then((_) => guard(_restartApi));

  Future<void> _restartApi() async {
    final AppSettings(:isApiOn, :isApiOpen, :apiPort, :apiKey) = state.settings;
    var status = const ApiServerStatus();
    if (isApiOn && apiKey != null) {
      status = await apiRepository.start(
        port: apiPort,
        key: apiKey,
        isOpenToNetwork: isApiOpen,
        handler: this,
      );
    } else {
      await apiRepository.stop();
    }
    if (!isClosed) emit(state.copyWith(apiServer: status));
  }

  @override
  List<String> get apiModels => [
    for (final id in const [qwenModelId, deepSeekModelId, lfmModelId])
      if (state.activeVariant(id) != null) id,
  ];

  @override
  String pickApiModel(String? wanted) {
    final models = apiModels;
    if (models.isEmpty) {
      throw const ApiException(
        503,
        'No chat model is downloaded in Emberaide yet.',
        code: 'no_model',
      );
    }
    if (wanted == null) {
      final loaded = state.engine.loadedModelId;
      return models.contains(loaded) ? loaded! : state.activeModel!.model;
    }
    return models.firstWhere(
      (id) => id == wanted.toLowerCase(),
      orElse: () => throw ApiException(
        404,
        'The model "$wanted" is not available. Use one of: '
        '${models.join(', ')}.',
        code: 'model_not_found',
        param: 'model',
      ),
    );
  }

  @override
  Stream<EngineMessage> answerApi(ApiRequest request, {required String model}) {
    final run = _ApiRun(newId('api'));
    run.output
      ..onListen = () {
        unawaited(_serve(run, request, model));
      }
      ..onCancel = () {
        if (run.isOver) return;
        run.isCancelled = true;
        run.freed.complete();
        if (run.isSent) _cancel(run);
      };
    return run.output.stream;
  }

  void _cancel(_ApiRun run) =>
      engineRepository.send({'type': 'cancel', 'id': run.id});

  Future<void> _serve(_ApiRun run, ApiRequest request, String model) async {
    if (_runs.length >= _maxWaiting) {
      return run.fail(
        const ApiException(
          429,
          'Too many requests are waiting. Try again later.',
          code: 'queue_full',
        ),
      );
    }
    _runs[run.id] = run;
    final before = _lastTurn;
    final turn = Completer<void>();
    _lastTurn = turn.future;
    try {
      await before;
      while (state.isBusy && !run.isOver) {
        await Future.any([
          run.freed.future,
          stream.firstWhere((state) => !state.isBusy, orElse: () => state),
        ]);
      }
      if (run.isOver || isClosed) return;
      emit(state.copyWith(isApiAnswering: true));
      final message = await _prepare(run, request, model);
      if (run.isOver) return;
      run.isSent = engineRepository.send(message);
      if (!run.isSent) {
        throw const ApiException(
          503,
          'The engine is not running, or the request is too large.',
        );
      }
      await run.engineDone.future;
    } on ApiException catch (error) {
      run.fail(error);
    } on Exception catch (error) {
      run.fail(ApiException(500, '$error'));
    } finally {
      _runs.remove(run.id);
      if (!isClosed && state.isApiAnswering) {
        emit(state.copyWith(isApiAnswering: false));
      }
      turn.complete();
    }
  }

  Future<Map<String, Object?>> _prepare(
    _ApiRun run,
    ApiRequest request,
    String model,
  ) async {
    final variant = state.activeVariant(model);
    if (variant == null) {
      throw const ApiException(503, 'The model was deleted.');
    }
    final hasPictures = request.messages.any((m) => m.pictures.isNotEmpty);
    if (hasPictures && !state.canSee(model)) {
      throw ApiException.badRequest(
        '$model cannot see images. Qwen 4 can, once its vision part is '
        'downloaded in Emberaide.',
        code: 'unsupported_content',
      );
    }
    return {
      'type': 'generate',
      'id': run.id,
      'client': true,
      'model': model,
      'variant': variant.id,
      'context': state.contextFor(model),
      'turbo': state.settings.isTurbo,
      'effort': request.effort,
      'messages': [
        for (final message in request.messages)
          {
            'role': message.role,
            'content': message.text,
            'reasoning': ?message.reasoning,
            if (message.toolCalls.isNotEmpty)
              'tool_calls': [
                for (final call in message.toolCalls)
                  {'name': call.name, 'args': call.args},
              ],
            if (message.pictures.isNotEmpty)
              'images': [
                for (final bytes in message.pictures)
                  await _sendPicture(bytes, model),
              ],
          },
      ],
      if (request.tools.isNotEmpty)
        'tools': [for (final tool in request.tools) tool.toJson()],
      'max_tokens': ?request.maxTokens,
      'temperature': ?request.temperature,
      'top_p': ?request.topP,
      'top_k': ?request.topK,
    };
  }

  /// Gives the engine a picture. Returns what a message needs to refer to it.
  Future<Map<String, Object?>> _sendPicture(
    Uint8List bytes,
    String model,
  ) async {
    final picture = await systemRepository.decodePicture(bytes);
    if (picture == null) {
      throw const ApiException.badRequest(
        'An image could not be opened.',
        code: 'invalid_image',
      );
    }
    final size = {'key': picture.key, 'w': picture.width, 'h': picture.height};
    engineRepository.send({
      'type': 'picture',
      'model': model,
      ...size,
      'rgb': picture.rgbBase64,
    });
    return size;
  }

  /// Handles a message of an API request. `false` when it isn't one.
  bool receiveApiMessage(EngineMessage message) {
    final run = _runs[message.id];
    if (run == null) return false;
    switch (message.type) {
      // The app shows that a model is loading.
      case 'load_start':
        return false;
      // The engine can't be stopped while it loads the model.
      case 'gen_start' when run.isCancelled:
        _cancel(run);
      case 'error':
        run
          ..fail(_errorOf(message.text('message')))
          ..finishEngine();
      case 'done' when message.flag('cancelled') && !run.isCancelled:
        run
          ..fail(const ApiException(503, 'The answer was stopped.'))
          ..finishEngine();
      case 'done':
        run
          ..add(message)
          ..end()
          ..finishEngine();
      default:
        run.add(message);
    }
    return true;
  }

  static ApiException _errorOf(String text) {
    if (text.startsWith('model-damaged:')) {
      return const ApiException(503, 'A model file on the PC is damaged.');
    }
    if (text.contains('context length')) {
      return ApiException.badRequest(text, code: 'context_length_exceeded');
    }
    return text.contains('cannot use tools')
        ? ApiException.badRequest(text, param: 'tools')
        : ApiException(503, text);
  }

  /// Ends every request, because the engine stopped.
  void abortApi(String error) {
    for (final run in [..._runs.values]) {
      run
        ..fail(ApiException(503, error))
        ..finishEngine();
    }
  }
}

final class _ApiRun {
  _ApiRun(this.id);

  final String id;
  final output = StreamController<EngineMessage>();

  /// Completes when the caller got its answer or went away.
  final freed = Completer<void>();

  /// Completes when the engine is done with it.
  final engineDone = Completer<void>();
  var isSent = false;
  var isCancelled = false;

  bool get isOver => freed.isCompleted;

  void add(EngineMessage message) {
    if (!isOver) output.add(message);
  }

  void fail(ApiException error) {
    if (isOver) return;
    output.addError(error);
    end();
  }

  void end() {
    if (isOver) return;
    freed.complete();
    unawaited(output.close());
  }

  void finishEngine() {
    if (!engineDone.isCompleted) engineDone.complete();
  }
}
