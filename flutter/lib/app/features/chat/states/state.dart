import 'package:local_maxxer/barrel.dart';

enum ChatWaitingObject { attach, send }

enum ChatField { message, messageFocus, scroll, reply }

/// What a new chat starts with. An open chat has its own values.
final class ChatDraft {
  const ChatDraft({this.useTools, this.folder, this.skillIds = const []});

  final bool? useTools;
  final String? folder;
  final List<String> skillIds;

  ChatDraft copyWith({
    bool? useTools,
    String? folder,
    List<String>? skillIds,
  }) => ChatDraft(
    useTools: useTools ?? this.useTools,
    folder: folder ?? this.folder,
    skillIds: skillIds ?? this.skillIds,
  );
}

final class ChatState extends WaitingObjectState<ChatWaitingObject> {
  ChatState({
    this.attachments = const [],
    this.draft = const ChatDraft(),
    this.waitingObjects = const [],
  });

  final List<Attachment> attachments;
  final ChatDraft draft;

  @override
  final List<ChatWaitingObject> waitingObjects;

  @override
  ChatState copyWith({
    List<Attachment>? attachments,
    ChatDraft? draft,
    List<ChatWaitingObject>? waitingObjects,
  }) => ChatState(
    attachments: attachments ?? this.attachments,
    draft: draft ?? this.draft,
    waitingObjects: waitingObjects ?? this.waitingObjects,
  );
}
