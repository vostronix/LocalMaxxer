import 'package:local_maxxer/barrel.dart';

/// Turns a chat into the messages the engine takes.
final class PromptBuilder {
  const PromptBuilder({
    required this.canSee,
    required this.canUseTools,
    required this.pictures,
  });

  /// The engine puts the picture here.
  static const pictureMark = '<|image_pad|>';

  final bool canSee;
  final bool canUseTools;

  /// By [Attachment.id].
  final Map<String, Picture> pictures;

  List<Map<String, Object?>> build(
    Iterable<ChatMessage> messages, {
    List<Skill> skills = const [],
  }) => [
    if (skills.isNotEmpty) {'role': 'system', 'content': _skillNote(skills)},
    for (final message in messages)
      if (message.isUser)
        _userMessage(message)
      else if (message.error == null || message.text.isNotEmpty)
        ..._answer(message),
  ];

  String _skillNote(List<Skill> skills) {
    final texts = [
      for (final skill in skills)
        '<skill name="${skill.name.replaceAll('"', "'")}">\n${skill.text}'
            '${skill.hasExtras && canUseTools ? '\n\nFiles that belong to this '
                      'skill are in ${skill.dir}' : ''}'
            '\n</skill>',
    ];
    return 'The user turned on the skills below for this chat. When a message '
        'is about what a skill covers, follow that skill. Otherwise ignore '
        'it. What the user says always comes first.\n\n${texts.join('\n\n')}';
  }

  Map<String, Object?> _userMessage(ChatMessage message) {
    final images = [
      if (canSee)
        for (final file in message.attachments) ?pictures[file.id],
    ];
    return {
      'role': 'user',
      'content': [
        for (final file in message.attachments) _describe(file),
        message.text,
      ].join('\n\n').trim(),
      if (images.isNotEmpty)
        'images': [
          for (final image in images)
            {'key': image.key, 'w': image.width, 'h': image.height},
        ],
    };
  }

  String _describe(Attachment file) {
    final about = 'name="${file.name}" path="${file.path}"';
    if (file.error case final error?) {
      return '<file $about>\n(The file could not be read: $error.)\n</file>';
    }
    return switch (file.kind) {
      .text => '<file $about>\n${file.text ?? ''}\n</file>',
      .image when canSee && pictures.containsKey(file.id) =>
        '<image $about>$pictureMark</image>',
      .image when canSee =>
        '<image $about>\n(The image could not be opened.)\n</image>',
      .image =>
        '<image $about>\n(An image is attached, but this model cannot see '
            'images.)\n</image>',
      .other =>
        '<file $about size="${file.bytes} B">\n(Binary file, contents not '
            'shown.${canUseTools ? ' Use your tools on the path if needed.' : ''}'
            ')\n</file>',
    };
  }

  /// An answer with tools becomes one message for each model turn, followed
  /// by what its tools returned.
  Iterable<Map<String, Object?>> _answer(ChatMessage message) sync* {
    final turns = {
      for (final step in message.steps) step.turn,
      for (final note in message.notes) note.turn,
    }.toList()..sort();
    if (turns.isEmpty) {
      yield {'role': 'assistant', 'content': message.text};
      return;
    }
    for (final turn in turns) {
      final note = message.notes.where((note) => note.turn == turn).firstOrNull;
      if (note != null) {
        yield {'role': 'assistant', 'content': note.said};
        yield {'role': 'user', 'content': note.note};
        continue;
      }
      final steps = message.steps.where((step) => step.turn == turn);
      final calls = steps.where((step) => !step.isText && step.name.isNotEmpty);
      final text = steps.map((step) => step.text ?? '').join().trim();
      if (text.isEmpty && calls.isEmpty) continue;
      yield {
        'role': 'assistant',
        'content': text,
        if (calls.isNotEmpty)
          'tool_calls': [
            for (final call in calls) {'name': call.name, 'args': call.args},
          ],
      };
      for (final call in calls) {
        yield {'role': 'tool', 'content': call.result ?? call.title};
      }
    }
  }
}
