import 'package:local_maxxer/barrel.dart';

enum ChatRole { user, assistant }

/// Speed and size of one answer.
final class AnswerStats {
  const AnswerStats({
    this.tokens = 0,
    this.firstTokenMs = 0,
    this.tokensPerSecond = 0,
    this.promptTokens = 0,
    this.reusedTokens = 0,
    this.contextUsed = 0,
    this.isContextFull = false,
    this.actions = 0,
    this.filesChanged = 0,
    this.linesAdded = 0,
    this.linesRemoved = 0,
  });

  /// Reads the engine's `stats`, which is also how they are saved.
  factory AnswerStats.fromJson(Map<String, Object?> json) {
    int integer(String key) => (json[key] as num?)?.toInt() ?? 0;
    double number(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return AnswerStats(
      tokens: integer('tokens'),
      firstTokenMs: number('ttft_ms'),
      tokensPerSecond: number('tok_s'),
      promptTokens: integer('prompt_tokens'),
      reusedTokens: integer('prefilled_tokens'),
      contextUsed: integer('context_used'),
      isContextFull: json['context_full'] == true,
      actions: integer('actions'),
      filesChanged: integer('files_changed'),
      linesAdded: integer('lines_added'),
      linesRemoved: integer('lines_removed'),
    );
  }

  final int tokens;
  final double firstTokenMs;
  final double tokensPerSecond;
  final int promptTokens;
  final int reusedTokens;
  final int contextUsed;
  final bool isContextFull;
  final int actions;
  final int filesChanged;
  final int linesAdded;
  final int linesRemoved;

  Map<String, Object?> toJson() => {
    'tokens': tokens,
    'ttft_ms': firstTokenMs,
    'tok_s': tokensPerSecond,
    'prompt_tokens': promptTokens,
    'prefilled_tokens': reusedTokens,
    'context_used': contextUsed,
    'context_full': isContextFull,
    'actions': actions,
    'files_changed': filesChanged,
    'lines_added': linesAdded,
    'lines_removed': linesRemoved,
  };
}

final class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    required this.createdAt,
    this.reasoning = '',
    this.thinkingMs,
    this.stats,
    this.error,
    this.isLive = false,
    this.isCancelled = false,
    this.usesTools = false,
    this.steps = const [],
    this.notes = const [],
    this.attachments = const [],
    this.skills = const [],
  });

  factory ChatMessage.fromJson(Map<String, Object?> json) => ChatMessage(
    role: ChatRole.values.asNameMap()[json['role']] ?? ChatRole.user,
    text: json['text'] as String? ?? '',
    createdAt: _date(json['createdAt']),
    reasoning: json['reasoning'] as String? ?? '',
    thinkingMs: (json['thinkingMs'] as num?)?.toInt(),
    stats: json['stats'] is Map
        ? AnswerStats.fromJson((json['stats']! as Map).cast())
        : null,
    error: json['error'] as String?,
    // An answer that was still being written when the app closed is over.
    isCancelled: json['isCancelled'] == true || json['isLive'] == true,
    usesTools: json['usesTools'] == true,
    steps: [
      for (final step in json['steps'] as List? ?? const [])
        ChatStep.fromJson((step as Map).cast()).ended(),
    ],
    notes: [
      for (final note in json['notes'] as List? ?? const [])
        TurnNote.fromJson((note as Map).cast()),
    ],
    attachments: [
      for (final file in json['attachments'] as List? ?? const [])
        Attachment.fromJson((file as Map).cast()),
    ],
    skills: (json['skills'] as List?)?.cast<String>() ?? const [],
  );

  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final String reasoning;
  final int? thinkingMs;
  final AnswerStats? stats;
  final String? error;

  /// The engine is still writing this message.
  final bool isLive;
  final bool isCancelled;
  final bool usesTools;

  /// Text and tool calls in order. Only filled when [usesTools] is set.
  final List<ChatStep> steps;
  final List<TurnNote> notes;
  final List<Attachment> attachments;
  final List<String> skills;

  bool get isUser => role == ChatRole.user;

  Map<String, Object?> toJson() => {
    'role': role.name,
    'text': text,
    'createdAt': createdAt.millisecondsSinceEpoch,
    if (reasoning.isNotEmpty) 'reasoning': reasoning,
    if (thinkingMs != null) 'thinkingMs': thinkingMs,
    if (stats != null) 'stats': stats!.toJson(),
    if (error != null) 'error': error,
    if (isLive) 'isLive': true,
    if (isCancelled) 'isCancelled': true,
    if (usesTools) 'usesTools': true,
    if (steps.isNotEmpty) 'steps': [for (final step in steps) step.toJson()],
    if (notes.isNotEmpty) 'notes': [for (final note in notes) note.toJson()],
    if (attachments.isNotEmpty)
      'attachments': [for (final file in attachments) file.toJson()],
    if (skills.isNotEmpty) 'skills': skills,
  };

  ChatMessage copyWith({
    String? text,
    String? reasoning,
    int? thinkingMs,
    AnswerStats? stats,
    String? error,
    bool? isLive,
    bool? isCancelled,
    List<ChatStep>? steps,
    List<TurnNote>? notes,
  }) => ChatMessage(
    role: role,
    text: text ?? this.text,
    createdAt: createdAt,
    reasoning: reasoning ?? this.reasoning,
    thinkingMs: thinkingMs ?? this.thinkingMs,
    stats: stats ?? this.stats,
    error: error ?? this.error,
    isLive: isLive ?? this.isLive,
    isCancelled: isCancelled ?? this.isCancelled,
    usesTools: usesTools,
    steps: steps ?? this.steps,
    notes: notes ?? this.notes,
    attachments: attachments,
    skills: skills,
  );
}

final class Chat {
  const Chat({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.isNamed = false,
    this.messages = const [],
    this.contextUsed = 0,
    this.folder,
    this.useTools,
    this.skillIds = const [],
    this.jobId,
  });

  factory Chat.fromJson(Map<String, Object?> json) => Chat(
    id: json['id']! as String,
    title: json['title'] as String? ?? '',
    createdAt: _date(json['createdAt']),
    updatedAt: _date(json['updatedAt']),
    isNamed: json['isNamed'] == true,
    messages: [
      for (final message in json['messages'] as List? ?? const [])
        ChatMessage.fromJson((message as Map).cast()),
    ],
    contextUsed: (json['contextUsed'] as num?)?.toInt() ?? 0,
    folder: json['folder'] as String?,
    useTools: json['useTools'] as bool?,
    skillIds: (json['skillIds'] as List?)?.cast<String>() ?? const [],
    jobId: json['jobId'] as String?,
  );

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The model gave this chat its title.
  final bool isNamed;
  final List<ChatMessage> messages;
  final int contextUsed;

  /// The folder the AI works in.
  final String? folder;

  /// `null` follows the setting for new chats.
  final bool? useTools;
  final List<String> skillIds;

  /// The job this chat is a run of.
  final String? jobId;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'isNamed': isNamed,
    'messages': [for (final message in messages) message.toJson()],
    'contextUsed': contextUsed,
    if (folder != null) 'folder': folder,
    if (useTools != null) 'useTools': useTools,
    if (skillIds.isNotEmpty) 'skillIds': skillIds,
    if (jobId != null) 'jobId': jobId,
  };

  Chat copyWith({
    String? title,
    DateTime? updatedAt,
    bool? isNamed,
    List<ChatMessage>? messages,
    int? contextUsed,
    String? folder,
    bool? useTools,
    List<String>? skillIds,
  }) => Chat(
    id: id,
    title: title ?? this.title,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isNamed: isNamed ?? this.isNamed,
    messages: messages ?? this.messages,
    contextUsed: contextUsed ?? this.contextUsed,
    folder: folder ?? this.folder,
    useTools: useTools ?? this.useTools,
    skillIds: skillIds ?? this.skillIds,
    jobId: jobId,
  );
}

DateTime _date(Object? value) =>
    DateTime.fromMillisecondsSinceEpoch((value as num?)?.toInt() ?? 0);
