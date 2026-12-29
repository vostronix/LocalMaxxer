import 'dart:async';

import 'package:local_maxxer/barrel.dart';

/// Chats and the answers the engine writes in them.
base mixin ChatActions on LocalMaxxerAppCore {
  static const _emitInterval = Duration(milliseconds: 60);

  AnswerBuilder? _answer;
  Timer? _emitTimer;

  /// Completes when the running answer is over.
  Completer<void>? _answerDone;

  /// Decoded pictures of the chats, by [Attachment.id].
  final _pictures = <String, Picture>{};

  void openChat(String? id) => emit(state.copyWith(openChatId: () => id));

  void renameChat(String id, String title) {
    final chat = state.chatById(id);
    if (chat == null || title.trim().isEmpty) return;
    putChat(chat.copyWith(title: title.trim(), isNamed: true));
  }

  Future<void> deleteChat(String id) async {
    if (state.answerRun?.chatId == id) await stopAnswer();
    final chat = state.chatById(id);
    if (chat == null) return;
    emit(
      state.copyWith(
        chats: [
          for (final chat in state.chats)
            if (chat.id != id) chat,
        ],
        openChatId: state.openChatId == id ? () => null : null,
      ),
    );
    for (final message in chat.messages) {
      for (final file in message.attachments) {
        if (_pictures.remove(file.id) != null) {
          engineRepository.send({'type': 'picture_drop', 'key': file.id});
        }
      }
    }
    await saveChats();
  }

  /// Creates an empty chat with the settings for new chats.
  Chat createChat({
    required String title,
    bool? useTools,
    String? folder,
    String? jobId,
  }) {
    final now = DateTime.now();
    final chat = Chat(
      id: newId('c'),
      title: title,
      createdAt: now,
      updatedAt: now,
      useTools: useTools ?? state.settings.useTools,
      folder: folder ?? state.settings.workspace,
      jobId: jobId,
      isNamed: jobId != null,
    );
    putChat(chat);
    return chat;
  }

  /// Adds a message to the open chat, or to a new one, and answers it.
  /// `false` when it could not be sent.
  Future<bool> sendMessage(
    String text, {
    List<Attachment> attachments = const [],
    Chat Function(Chat chat)? prepare,
  }) async {
    if (!_canAnswer()) return false;
    final title = text.trim().isEmpty ? attachments.first.name : text.trim();
    var chat = state.openChat;
    if (chat == null) {
      chat = createChat(title: _shortTitle(title));
      if (prepare != null) chat = prepare(chat);
      openChat(chat.id);
    }
    final now = DateTime.now();
    putChat(
      chat.copyWith(
        updatedAt: now,
        messages: [
          ...chat.messages,
          ChatMessage(
            role: .user,
            text: text.trim(),
            createdAt: now,
            attachments: attachments,
          ),
        ],
      ),
    );
    await answer(chat.id);
    return true;
  }

  String _shortTitle(String text) {
    final line = text.split('\n').first;
    return line.length <= 48 ? line : '${line.substring(0, 47).trimRight()}…';
  }

  bool _canAnswer() {
    final problem = state.activeModel == null
        ? AppTexts.noModel
        : !state.engine.isRunning
        ? AppTexts.engineOff
        : state.isBusy
        ? AppTexts.busy
        : null;
    if (problem != null) showMessage(problem, type: .warning);
    return problem == null;
  }

  /// Replaces everything after the last user message with a new answer.
  Future<void> retry(String chatId) async {
    final chat = state.chatById(chatId);
    if (chat == null || !_canAnswer()) return;
    final last = chat.messages.lastIndexWhere((message) => message.isUser);
    if (last < 0) return;
    putChat(chat.copyWith(messages: chat.messages.sublist(0, last + 1)));
    await answer(chatId);
  }

  /// Lets the model answer the last message. Completes when it has started.
  Future<void> answer(
    String chatId, {
    String? jobId,
    bool? askBeforeActions,
  }) async {
    final chat = state.chatById(chatId);
    final model = state.activeModel;
    if (chat == null || model == null || state.isBusy) return;
    final id = newId('g');
    final settings = state.settings;
    final info = state.plan?.modelById(model.model);
    final useTools =
        (chat.useTools ?? settings.useTools) && (info?.supportsTools ?? true);
    final skills = [
      for (final skill in state.skills)
        if (chat.skillIds.contains(skill.id)) skill,
    ];
    final reply = ChatMessage(
      role: .assistant,
      text: '',
      createdAt: DateTime.now(),
      isLive: true,
      usesTools: useTools,
      skills: [for (final skill in skills) skill.name],
    );
    _answer = AnswerBuilder(reply);
    _answerDone = Completer();
    putChat(chat.copyWith(messages: [...chat.messages, reply]));
    emit(
      state.copyWith(
        answerRun: () => AnswerRun(id: id, chatId: chatId, jobId: jobId),
      ),
    );

    try {
      final canSee = state.canSee(model.model);
      if (canSee) await _sendPictures(chat, model.model);
      final prompt = PromptBuilder(
        canSee: canSee,
        canUseTools: useTools,
        pictures: _pictures,
      );
      final workspace = useTools
          ? await systemRepository.prepareWorkspace(chat.folder)
          : null;
      // Stopped while the pictures were read.
      if (state.answerRun?.id != id) return;
      if (state.answerRun!.isStopping) return _finish(isCancelled: true);
      final isSent = engineRepository.send({
        'type': 'generate',
        'id': id,
        'chat': chatId,
        'messages': prompt.build(chat.messages, skills: skills),
        'model': model.model,
        'variant': model.id,
        'context': state.contextFor(model.model),
        'turbo': settings.isTurbo,
        'effort': _effortFor(model.model),
        'think_limit': settings.thinkingLimit.tokens,
        'plain': !useTools,
        'fold': true,
        if (!chat.isNamed && chat.messages.length == 1) 'name': true,
        if (useTools)
          'agent': {
            'workspace': workspace,
            'allow': <String>[],
            'bypass': !(askBeforeActions ?? settings.askBeforeActions),
            'research': {
              'lookups': settings.researchLimit.lookups,
              'secs': settings.researchLimit.seconds,
            },
            'video': false,
            'skills': [
              for (final skill in skills)
                if (skill.hasExtras) skill.dir,
            ],
            'used': chat.messages.any((message) => message.steps.isNotEmpty),
            'unattended': jobId != null,
          },
      });
      if (!isSent) _finish(error: AppTexts.promptNotSent);
      _chatNamedBy[id] = chatId;
    } on Exception catch (error) {
      if (state.answerRun?.id == id) _finish(error: '$error');
    }
  }

  /// Only Qwen has levels. The other models think or don't.
  String _effortFor(String model) {
    final effort = state.settings.effort;
    if (model == qwenModelId || effort == ThinkingEffort.off) {
      return effort.name;
    }
    return ThinkingEffort.high.name;
  }

  Future<void> _sendPictures(Chat chat, String model) async {
    for (final message in chat.messages) {
      for (final file in message.attachments) {
        if (file.kind != .image || file.error != null) continue;
        final picture =
            _pictures[file.id] ?? await systemRepository.readPicture(file);
        if (picture == null) continue;
        _pictures[file.id] = picture;
        // The engine skips the ones it still has.
        engineRepository.send({
          'type': 'picture',
          'model': model,
          'key': picture.key,
          'w': picture.width,
          'h': picture.height,
          'rgb': picture.rgbBase64,
        });
      }
    }
  }

  /// Stops the running answer and waits until it is over.
  Future<void> stopAnswer() async {
    final run = state.answerRun;
    if (run == null) return;
    emit(state.copyWith(answerRun: () => run.copyWith(isStopping: true)));
    engineRepository.send({'type': 'cancel', 'id': run.id});
    await _answerDone?.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => _finish(isCancelled: true),
    );
  }

  /// Answers the engine's question whether [step] may run.
  void decide(ChatStep step, {required bool allow, bool always = false}) {
    final run = state.answerRun;
    if (run == null) return;
    engineRepository.send({
      'type': 'tool_decision',
      'id': run.id,
      'call': step.call,
      'allow': allow,
      'always': always,
    });
    _applyLocally({'type': 'tool_start', 'call': step.call});
  }

  void answerQuestion(ChatStep step, String text) {
    final run = state.answerRun;
    if (run == null || text.trim().isEmpty) return;
    engineRepository.send({
      'type': 'tool_answer',
      'id': run.id,
      'call': step.call,
      'text': text.trim(),
    });
    _applyLocally({
      'type': 'tool_result',
      'call': step.call,
      'ok': true,
      'title': text.trim(),
      'model': text.trim(),
    });
  }

  /// Shows the user's decision before the engine confirms it.
  void _applyLocally(Map<String, Object?> message) {
    _answer?.add(EngineMessage(message));
    _emitAnswer();
  }

  /// Handles a message of the running answer. `false` when it isn't one.
  bool receiveChatMessage(EngineMessage message) {
    if (message.type == 'title') {
      // The title can arrive after the answer is over.
      final chat = _chatNamedBy.remove(message.id);
      if (chat != null) renameChat(chat, message.text('text'));
      return true;
    }
    final run = state.answerRun;
    final answer = _answer;
    if (run == null || answer == null || message.id != run.id) return false;
    switch (message.type) {
      case 'load_start':
        _setPhase(.loading);
      case 'gen_start':
        _setPhase(.reading);
      case 'gen_progress':
        final total = message.number('total');
        _setPhase(
          .reading,
          progress: total > 0 ? message.number('read') / total : null,
        );
      case 'look_progress':
        _setPhase(.looking, progress: message.number('percent') / 100);
      case 'tool_exec':
        unawaited(_runTool(run.id, message));
      case 'done':
        _finish(
          stats: AnswerStats.fromJson(message.object('stats')),
          isCancelled: message.flag('cancelled'),
        );
      case 'error':
        _finish(error: message.text('message'));
      default:
        answer.add(message);
        _setPhase(answer.isThinking ? .thinking : .writing);
        _emitTimer ??= Timer(_emitInterval, _emitAnswer);
    }
    return true;
  }

  /// The chat that each answer belongs to, for its title.
  final _chatNamedBy = <String?, String>{};

  void _setPhase(AnswerPhase phase, {double? progress}) {
    final run = state.answerRun!;
    if (run.phase == phase && run.progress == progress) return;
    emit(
      state.copyWith(
        answerRun: () => run.copyWith(phase: phase, progress: () => progress),
      ),
    );
  }

  void _emitAnswer() {
    _emitTimer?.cancel();
    _emitTimer = null;
    final chat = state.chatById(state.answerRun?.chatId);
    final answer = _answer;
    if (chat == null || answer == null) return;
    putChat(
      chat.copyWith(
        messages: [
          ...chat.messages.take(chat.messages.length - 1),
          answer.build(),
        ],
      ),
    );
  }

  void _finish({AnswerStats? stats, String? error, bool isCancelled = false}) {
    final run = state.answerRun;
    if (run == null) return;
    _answer?.finish(stats: stats, error: error, isCancelled: isCancelled);
    _emitAnswer();
    _answer = null;
    final chat = state.chatById(run.chatId);
    if (chat != null) {
      putChat(
        chat.copyWith(
          updatedAt: DateTime.now(),
          contextUsed: stats?.contextUsed,
        ),
      );
    }
    emit(state.copyWith(answerRun: () => null));
    if (run.jobId case final jobId?) {
      onJobFinished(
        jobId,
        error != null
            ? .error
            : isCancelled
            ? .stopped
            : .done,
      );
    }
    unawaited(saveChats());
    _answerDone?.complete();
    _answerDone = null;
  }

  void onJobFinished(String jobId, JobStatus status);

  /// The engine stopped by itself, so nothing will finish the answer.
  void abortAnswer(String error) => _finish(error: error);

  /// Runs a tool the engine leaves to the app.
  Future<void> _runTool(String runId, EngineMessage message) async {
    final name = message.text('name');
    final output = switch (name) {
      'browser' ||
      'web_search' ||
      'web_fetch' => await webRepository.run(name, message.object('args')),
      _ => ToolOutput.failed(AppTexts.toolNotAvailable(name)),
    };
    engineRepository.send({
      'type': 'tool_output',
      'id': runId,
      'call': message.text('call'),
      'ok': output.isOk,
      'text': output.text,
      'title': output.title ?? AppTexts.toolFailed,
      'added': 0,
      'removed': 0,
    });
  }

  @override
  Future<void> close() {
    _emitTimer?.cancel();
    return super.close();
  }
}
