enum StepStatus {
  preparing,
  pending,
  asking,
  running,
  question,
  done,
  error,
  denied;

  bool get isOpen => switch (this) {
    preparing || pending || asking || running || question => true,
    _ => false,
  };
}

/// A piece of an answer that uses tools: text, or one tool call.
final class ChatStep {
  const ChatStep.text({required this.turn, required this.text})
    : call = null,
      name = '',
      kind = '',
      label = '',
      args = const {},
      status = StepStatus.done,
      title = '',
      detail = '',
      result = null,
      preview = '',
      question = '',
      added = 0,
      removed = 0;

  const ChatStep.tool({
    required this.turn,
    this.call,
    this.name = '',
    this.kind = '',
    this.label = '',
    this.args = const {},
    this.status = StepStatus.preparing,
    this.title = '',
    this.detail = '',
    this.result,
    this.preview = '',
    this.question = '',
    this.added = 0,
    this.removed = 0,
  }) : text = null;

  factory ChatStep.fromJson(Map<String, Object?> json) {
    final turn = (json['turn'] as num?)?.toInt() ?? 0;
    final text = json['text'] as String?;
    if (text != null) return ChatStep.text(turn: turn, text: text);
    return ChatStep.tool(
      turn: turn,
      call: json['call'] as String?,
      name: json['name'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      label: json['label'] as String? ?? '',
      args: (json['args'] as Map?)?.cast<String, Object?>() ?? const {},
      status: StepStatus.values.asNameMap()[json['status']] ?? StepStatus.error,
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      result: json['result'] as String?,
      added: (json['added'] as num?)?.toInt() ?? 0,
      removed: (json['removed'] as num?)?.toInt() ?? 0,
    );
  }

  /// Which model turn of the answer this belongs to.
  final int turn;

  /// Set for text, `null` for a tool call.
  final String? text;
  final String? call;
  final String name;
  final String kind;
  final String label;
  final Map<String, Object?> args;
  final StepStatus status;
  final String title;
  final String detail;

  /// What the model was told the tool returned.
  final String? result;

  /// What the user is asked to allow.
  final String preview;
  final String question;
  final int added;
  final int removed;

  bool get isText => text != null;

  /// The step after its answer is over: whatever was open has been stopped.
  ChatStep ended() =>
      !isText && status.isOpen ? copyWith(status: StepStatus.error) : this;

  Map<String, Object?> toJson() => isText
      ? {'turn': turn, 'text': text}
      : {
          'turn': turn,
          'call': call,
          'name': name,
          'kind': kind,
          'label': label,
          'args': args,
          'status': status.name,
          'title': title,
          'detail': detail,
          'result': result,
          'added': added,
          'removed': removed,
        };

  ChatStep copyWith({
    StepStatus? status,
    String? title,
    String? detail,
    String? result,
    String? preview,
    String? question,
    int? added,
    int? removed,
  }) => ChatStep.tool(
    turn: turn,
    call: call,
    name: name,
    kind: kind,
    label: label,
    args: args,
    status: status ?? this.status,
    title: title ?? this.title,
    detail: detail ?? this.detail,
    result: result ?? this.result,
    preview: preview ?? this.preview,
    question: question ?? this.question,
    added: added ?? this.added,
    removed: removed ?? this.removed,
  );
}

/// A turn the engine threw away and asked the model to do again.
final class TurnNote {
  const TurnNote({required this.turn, required this.said, required this.note});

  factory TurnNote.fromJson(Map<String, Object?> json) => TurnNote(
    turn: (json['turn'] as num?)?.toInt() ?? 0,
    said: json['said'] as String? ?? '',
    note: json['note'] as String? ?? '',
  );

  final int turn;
  final String said;
  final String note;

  Map<String, Object?> toJson() => {'turn': turn, 'said': said, 'note': note};
}
