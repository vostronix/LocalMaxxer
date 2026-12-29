import 'package:local_maxxer/barrel.dart';

@immutable
final class MessageData {
  const MessageData({
    required this.isUser,
    required this.text,
    required this.copyText,
    required this.parts,
    required this.attachments,
    this.reasoning = '',
    this.thinkingLabel,
    this.activity,
    this.activityProgress,
    this.error,
    this.note,
    this.stats,
    this.skillsLabel,
    this.canCopy = false,
    this.canRetry = false,
  });

  final bool isUser;
  final String text;
  final String copyText;

  /// Text ([String]) and tool calls ([StepData]) of an answer, in order.
  final List<Object> parts;
  final List<String> attachments;
  final String reasoning;
  final String? thinkingLabel;

  /// What the AI is doing right now.
  final String? activity;
  final double? activityProgress;
  final String? error;
  final String? note;
  final String? stats;
  final String? skillsLabel;
  final bool canCopy;
  final bool canRetry;
}

enum StepLook { running, done, failed }

@immutable
final class StepData {
  const StepData({
    required this.step,
    required this.title,
    required this.icon,
    required this.look,
    required this.detail,
    this.changes,
    this.question,
    this.needsDecision = false,
  });

  /// Handed back to the cubit. Not shown.
  final ChatStep step;
  final String title;
  final IconData icon;
  final StepLook look;
  final String detail;
  final String? changes;
  final String? question;
  final bool needsDecision;
}

@immutable
final class AttachmentData {
  const AttachmentData({
    required this.id,
    required this.name,
    required this.detail,
    required this.isProblem,
  });

  final String id;
  final String name;
  final String detail;
  final bool isProblem;
}

final class ChatViewModel extends CubitViewModel<ChatCubit, ChatState> {
  ChatViewModel(super.cubit);

  LocalMaxxerAppState get _app => cubit.app<LocalMaxxerAppCubit>().state;
  Chat? get _chat => _app.openChat;
  ModelVariant? get _model => _app.activeModel;
  AppSettings get _settings => _app.settings;

  // Header

  String get title => _chat?.title ?? 'New chat';

  String? get speed {
    final stats = _chat?.messages.lastOrNull?.stats;
    if (stats == null || stats.tokens == 0) return null;
    return 'First token ${(stats.firstTokenMs / 1000).toStringAsFixed(2)} s · '
        '${stats.tokensPerSecond.toStringAsFixed(1)} tokens/s';
  }

  // Empty chat

  bool get isEmpty => _chat?.messages.isEmpty ?? true;
  bool get hasModel => _model != null;
  String get emptyTitle => hasModel ? 'What can I do for you?' : 'No model yet';
  String get emptyMessage => hasModel
      ? 'Everything runs on this computer.'
      : 'Download a model to start chatting.';
  String get openModelsLabel => 'Choose a model';
  List<String> get suggestions => const [
    'Explain a hard topic in simple words',
    'Help me write an email',
    'Find the bug in my code',
  ];

  // Messages

  /// Changes when another chat is opened.
  String? get chatId => _chat?.id;
  int get messageCount => _chat?.messages.length ?? 0;

  MessageData message(int index) {
    final messages = _chat!.messages;
    final message = messages[index];
    final isLast = index == messages.length - 1;
    if (message.isUser) {
      return MessageData(
        isUser: true,
        text: message.text,
        copyText: message.text,
        parts: const [],
        attachments: [for (final file in message.attachments) file.name],
        canCopy: message.text.isNotEmpty,
        // An answer that never came, e.g. because the app was closed.
        canRetry: isLast && !_app.isBusy,
      );
    }
    final run = message.isLive ? _app.answerRun : null;
    final stats = message.stats;
    return MessageData(
      isUser: false,
      text: message.text,
      copyText: message.text,
      parts: message.usesTools
          ? [
              for (final step in message.steps)
                if (!step.isText)
                  _step(step, message.isLive)
                else if (step.text!.trim().isNotEmpty)
                  step.text!,
            ]
          : [if (message.text.isNotEmpty) message.text],
      attachments: const [],
      reasoning: message.reasoning,
      thinkingLabel: switch (message.thinkingMs) {
        final ms? =>
          'Thought for '
              '${AppTexts.duration(Duration(milliseconds: ms))}',
        null when message.reasoning.isNotEmpty => 'Thinking',
        null => null,
      },
      activity: run == null ? null : _activity(run, message),
      activityProgress: run?.progress,
      error: message.error,
      note: message.isCancelled
          ? 'Stopped'
          : stats?.isContextFull ?? false
          ? 'The context is full. Choose a longer one below, or start a new '
                'chat.'
          : null,
      stats: stats == null ? null : _stats(stats),
      skillsLabel: message.skills.isEmpty
          ? null
          : 'Skills: ${message.skills.join(', ')}',
      canCopy: !message.isLive && message.text.isNotEmpty,
      canRetry: !message.isLive && isLast && !_app.isBusy,
    );
  }

  String? _activity(AnswerRun run, ChatMessage message) {
    if (run.isStopping) return 'Stopping';
    final steps = message.steps;
    // The open step says what is going on.
    if (steps.isNotEmpty && !steps.last.isText && steps.last.status.isOpen) {
      return null;
    }
    return switch (run.phase) {
      .starting => 'Starting',
      .loading => 'Loading the model',
      .reading => 'Reading',
      .looking => 'Looking at the pictures',
      .thinking => null,
      .writing => message.text.isEmpty ? 'Working' : null,
    };
  }

  String _stats(AnswerStats stats) => [
    '${stats.tokens} tokens',
    '${stats.tokensPerSecond.toStringAsFixed(1)} tokens/s',
    if (stats.actions > 0)
      stats.actions == 1 ? '1 action' : '${stats.actions} actions',
    if (stats.filesChanged > 0)
      '${stats.filesChanged == 1 ? '1 file' : '${stats.filesChanged} files'} '
          'changed (+${stats.linesAdded} −${stats.linesRemoved})',
  ].join(' · ');

  StepData _step(ChatStep step, bool isLive) {
    final target = [
      for (final key in ['command', 'path', 'query', 'url', 'question', 'name'])
        if (step.args[key] case final String value when value.isNotEmpty) value,
    ].firstOrNull;
    final label = step.label.isNotEmpty ? step.label : step.name;
    return StepData(
      step: step,
      title: switch (step.status) {
        .preparing => 'Preparing the next step',
        .error when step.title.isEmpty => '$label was stopped',
        .denied => 'Not allowed: ${target ?? label}',
        _ when step.title.isNotEmpty => step.title,
        _ => [label, ?target?.split('\n').first].join(' '),
      },
      icon: switch (step.kind) {
        'read' => Icons.description_outlined,
        'edit' => Icons.edit_outlined,
        'exec' => Icons.terminal,
        'web' => Icons.public,
        'ask' => Icons.help_outline,
        'skill' => Icons.auto_awesome_outlined,
        _ => Icons.build_outlined,
      },
      look: switch (step.status) {
        .done => .done,
        .error || .denied => .failed,
        _ => .running,
      },
      detail: [
        if (step.status == .asking && step.preview.isNotEmpty)
          step.preview
        else ...[
          if (step.kind == 'exec') ?target,
          if (step.detail.isNotEmpty) step.detail else ?step.result,
        ],
      ].join('\n\n'),
      changes: step.added + step.removed == 0
          ? null
          : '+${step.added} −${step.removed}',
      question: step.status == .question ? step.question : null,
      needsDecision: isLive && step.status == .asking,
    );
  }

  String get askTitle => 'May the AI do this?';
  String get allowLabel => 'Allow';
  String get alwaysLabel => 'Always in this answer';
  String get denyLabel => "Don't allow";
  String get replyHint => 'Your answer';
  String get replyLabel => 'Answer';
  String get retryLabel => 'Retry';
  String get copyLabel => AppTexts.copy;

  // Message field

  String get messageHint => switch (_model) {
    final model? => 'Message ${AppTexts.modelName(model.model)}',
    null => 'Download a model first',
  };
  String get attachTooltip => 'Add files';
  String get sendTooltip => 'Send';
  String get stopTooltip => 'Stop';
  bool get isAnswering => _app.answerRun != null;
  bool get canSend => hasModel && !_app.isBusy && state.waitingObjects.isEmpty;
  bool get isAttaching =>
      state.waitingObjects.contains(ChatWaitingObject.attach);

  List<AttachmentData> get attachments => [
    for (final file in state.attachments)
      AttachmentData(
        id: file.id,
        name: file.name,
        detail: _attachmentDetail(file),
        isProblem: file.error != null || file.kind == .other || _isBlind(file),
      ),
  ];

  bool _isBlind(Attachment file) =>
      file.kind == .image && !_app.canSee(_model?.model ?? '');

  String _attachmentDetail(Attachment file) =>
      file.error ??
      (_isBlind(file)
          ? 'This model cannot see images'
          : file.kind == .other
          ? 'Only the name is sent'
          : AppTexts.bytes(file.bytes));

  bool get supportsTools =>
      _app.plan?.modelById(_model?.model)?.supportsTools ?? true;
  bool get usesTools =>
      supportsTools &&
      (_chat?.useTools ?? state.draft.useTools ?? _settings.useTools);
  String get toolsLabel => 'Tools';
  String get toolsTooltip => usesTools
      ? 'The AI can use files, the terminal and the web'
      : 'The AI only answers';

  String get folderLabel =>
      switch (_chat?.folder ?? state.draft.folder ?? _settings.workspace) {
        final folder? => folder.split(RegExp(r'[/\\]')).last,
        null => AppTexts.defaultFolder,
      };
  String get folderTooltip => 'The folder the AI works in';

  String get permissionLabel =>
      _settings.askBeforeActions ? 'Asks first' : 'Runs everything';
  List<ChoiceData<bool>> get permissions => [
    ChoiceData(
      value: true,
      label: 'Ask first',
      detail: 'You allow changes and commands one by one.',
      isSelected: _settings.askBeforeActions,
    ),
    ChoiceData(
      value: false,
      label: 'Run everything',
      detail: 'The AI changes files and runs commands without asking.',
      isSelected: !_settings.askBeforeActions,
    ),
  ];

  bool get _hasLevels => _model?.model == qwenModelId;
  bool get isThinking => _settings.effort != ThinkingEffort.off;
  String get effortLabel => !isThinking
      ? 'Thinking off'
      : _hasLevels
      ? 'Thinking: ${_effortName(_settings.effort)}'
      : 'Thinking on';

  List<ChoiceData<ThinkingEffort>> get efforts => [
    for (final effort
        in _hasLevels
            ? ThinkingEffort.values
            : const [ThinkingEffort.off, ThinkingEffort.high])
      ChoiceData(
        value: effort,
        label: _hasLevels || effort == .off ? _effortName(effort) : 'On',
        isSelected: _hasLevels
            ? effort == _settings.effort
            : (effort == .off) == !isThinking,
      ),
  ];

  static String _effortName(ThinkingEffort effort) => switch (effort) {
    .off => 'Off',
    .low => 'Low',
    .high => 'High',
    .xhigh => 'Extra high',
  };

  List<ChoiceData<String>> get skills => [
    for (final skill in _app.skills)
      ChoiceData(
        value: skill.id,
        label: skill.name,
        detail: skill.description,
        isSelected: _skillIds.contains(skill.id),
      ),
  ];
  List<String> get _skillIds => _chat?.skillIds ?? state.draft.skillIds;
  bool get hasSkillsOn => skills.any((skill) => skill.isSelected);
  String get skillsLabel {
    final count = skills.where((skill) => skill.isSelected).length;
    return count == 0 ? 'Skills' : 'Skills: $count';
  }

  String get modelLabel => switch (_model) {
    final model? => AppTexts.modelName(model.model),
    null => 'No model',
  };
  List<ChoiceData<ModelVariant>> get models => [
    for (final id in const [qwenModelId, deepSeekModelId, lfmModelId])
      for (final variant in _app.downloadedVariants(id))
        ChoiceData(
          value: variant,
          label: AppTexts.modelName(id),
          detail: variant.label,
          isSelected: variant == _model,
        ),
  ];

  int get _context => _app.contextFor(_model?.model ?? '');
  String get contextLabel =>
      '${AppTexts.tokens(_chat?.contextUsed ?? 0)} / '
      '${AppTexts.tokens(_context)}';
  String get contextTooltip => 'Context: how much of the chat the AI remembers';
  List<ChoiceData<int>> get contexts {
    final max = _app.plan?.modelById(_model?.model)?.contextMax ?? 32768;
    return [
      for (var size = 4096; size <= max; size *= 2)
        ChoiceData(
          value: size,
          label: '${AppTexts.tokens(size)} tokens',
          isSelected: size == _context,
        ),
    ];
  }
}
