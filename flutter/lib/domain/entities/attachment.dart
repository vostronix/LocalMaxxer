enum AttachmentKind { text, image, other }

/// A file added to a chat message. Text is kept with the chat, so the message
/// still works when the file changes or goes away.
final class Attachment {
  const Attachment({
    required this.id,
    required this.name,
    required this.path,
    required this.kind,
    required this.bytes,
    this.text,
    this.error,
  });

  factory Attachment.fromJson(Map<String, Object?> json) => Attachment(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    path: json['path'] as String? ?? '',
    kind:
        AttachmentKind.values.asNameMap()[json['kind']] ?? AttachmentKind.other,
    bytes: (json['bytes'] as num?)?.toInt() ?? 0,
    text: json['text'] as String?,
    error: json['error'] as String?,
  );

  final String id;
  final String name;
  final String path;
  final AttachmentKind kind;
  final int bytes;
  final String? text;
  final String? error;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'path': path,
    'kind': kind.name,
    'bytes': bytes,
    if (text != null) 'text': text,
    if (error != null) 'error': error,
  };
}

/// An image as the engine's vision encoder takes it: raw RGB, base64 encoded.
final class Picture {
  const Picture({
    required this.key,
    required this.width,
    required this.height,
    required this.rgbBase64,
  });

  final String key;
  final int width;
  final int height;
  final String rgbBase64;
}
