import 'dart:convert';
import 'dart:typed_data';

import 'package:emberaide/barrel.dart';

/// A request to `/v1/chat/completions`.
final class OpenAiRequest {
  const OpenAiRequest({
    required this.request,
    this.isStreaming = false,
    this.includeUsage = false,
    this.stops = const [],
  });

  /// Throws an [ApiException] when [body] can't be used.
  factory OpenAiRequest.fromJson(Map<String, Object?> body) {
    if (body['n'] case final n? when n != 1) {
      throw const ApiException.badRequest(
        'Only one answer per request is supported (n = 1).',
        param: 'n',
      );
    }
    final (tools, toolNote) = _tools(body['tools'], body['tool_choice']);
    final note = [
      toolNote,
      _formatNote(body['response_format']),
    ].where((text) => text.isNotEmpty).join('\n');
    final options = body['stream_options'];
    final model = body['model'];
    return OpenAiRequest(
      isStreaming: body['stream'] == true,
      includeUsage: options is Map && options['include_usage'] == true,
      stops: _stops(body['stop']),
      request: ApiRequest(
        model: model is String && model.isNotEmpty && model != 'default'
            ? model
            : null,
        messages: _withNote(_messages(body['messages']), note),
        tools: tools,
        effort: _effort(body),
        maxTokens:
            (_number(body, 'max_completion_tokens', 1, 10000000) ??
                    _number(body, 'max_tokens', 1, 10000000))
                ?.toInt(),
        temperature: _number(body, 'temperature', 0, 2)?.toDouble(),
        topP: _number(body, 'top_p', 0, 1)?.toDouble(),
        topK: _number(body, 'top_k', 1, 1000)?.toInt(),
      ),
    );
  }

  final ApiRequest request;
  final bool isStreaming;
  final bool includeUsage;
  final List<String> stops;

  static const _roles = {
    'system': 'system',
    'developer': 'system',
    'user': 'user',
    'assistant': 'assistant',
    'tool': 'tool',
    'function': 'tool',
  };

  static List<ApiMessage> _messages(Object? json) {
    if (json is! List || json.isEmpty) {
      throw const ApiException.badRequest(
        '"messages" has to be a list with at least one message.',
        param: 'messages',
      );
    }
    return [
      for (final (index, message) in json.indexed)
        _message(message, 'messages[$index]'),
    ];
  }

  static ApiMessage _message(Object? json, String at) {
    if (json is! Map) {
      throw ApiException.badRequest(
        'Every message has to be an object.',
        param: at,
      );
    }
    final role = _roles[json['role']];
    if (role == null) {
      throw ApiException.badRequest(
        'Unknown role "${json['role']}".',
        param: '$at.role',
      );
    }
    final pictures = <Uint8List>[];
    final text = _content(json['content'], '$at.content', pictures);
    // Agents answer a tool call with an image when they open an image file.
    if (pictures.isNotEmpty && role != 'user' && role != 'tool') {
      throw ApiException.badRequest(
        'Only user and tool messages can have images.',
        param: '$at.content',
      );
    }
    if (role != 'assistant') {
      return ApiMessage(role: role, text: text, pictures: pictures);
    }
    final reasoning = json['reasoning_content'] ?? json['reasoning'];
    return ApiMessage(
      role: role,
      text: text,
      reasoning: reasoning is String ? reasoning : null,
      toolCalls: [
        if (json['tool_calls'] case final List calls)
          for (final (index, call) in calls.indexed)
            _toolCall(call, '$at.tool_calls[$index]'),
      ],
    );
  }

  static ApiToolCall _toolCall(Object? json, String at) {
    final function = json is Map ? json['function'] : null;
    final name = function is Map ? function['name'] : null;
    if (function is! Map || name is! String) {
      throw ApiException.badRequest(
        'A tool call has no function name.',
        param: at,
      );
    }
    var args = function['arguments'];
    if (args is String) {
      try {
        args = args.trim().isEmpty ? null : jsonDecode(args);
      } on FormatException {
        throw ApiException.badRequest(
          'Tool call arguments are not valid JSON.',
          param: '$at.function.arguments',
        );
      }
    }
    return ApiToolCall(name: name, args: args is Map ? args.cast() : const {});
  }

  /// The text of a message. Its images are added to [pictures].
  static String _content(Object? json, String at, List<Uint8List> pictures) {
    // Text can't pretend to be a picture.
    String clean(Object? text) =>
        '${text ?? ''}'.replaceAll(ApiMessage.pictureMark, '');
    if (json == null) return '';
    if (json is String) return clean(json);
    if (json is! List) {
      throw ApiException.badRequest(
        'Message content has to be text or a list of parts.',
        param: at,
      );
    }
    return [
      for (final part in json)
        switch (part) {
          String() => clean(part),
          {'type': 'text' || 'input_text' || 'output_text'} => clean(
            part['text'],
          ),
          {'type': 'refusal'} => clean(part['refusal']),
          {'type': 'image_url', 'image_url': {'url': final String url}} ||
          {
            'type': 'image_url' || 'input_image',
            'image_url': final String url,
          } => _picture(url, at, pictures),
          _ => throw ApiException.badRequest(
            'Only text and images are supported, not '
            '"${part is Map ? part['type'] : 'unknown'}" parts.',
            param: at,
            code: 'unsupported_content',
          ),
        },
    ].join('\n');
  }

  static String _picture(String url, String at, List<Uint8List> pictures) {
    // Loading web addresses would let callers reach other computers from here.
    if (!url.startsWith('data:')) {
      throw ApiException.badRequest(
        'Send images as base64 data URLs (data:image/png;base64,...). '
        'Emberaide does not load images from web addresses.',
        param: at,
        code: 'unsupported_image_url',
      );
    }
    try {
      pictures.add(UriData.parse(url).contentAsBytes());
    } on FormatException {
      throw ApiException.badRequest(
        'An image is not a valid data URL.',
        param: at,
        code: 'invalid_image',
      );
    }
    return ApiMessage.pictureMark;
  }

  static final _toolName = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  /// The tools the model gets, and what else it is told about them.
  static (List<ApiTool>, String) _tools(Object? json, Object? choice) {
    if (json == null || choice == 'none') return (const [], '');
    if (json is! List) {
      throw const ApiException.badRequest(
        '"tools" has to be a list.',
        param: 'tools',
      );
    }
    final tools = [
      for (final (index, tool) in json.indexed) _tool(tool, 'tools[$index]'),
    ];
    if (choice case {'function': {'name': final String name}}) {
      final only = [
        for (final tool in tools)
          if (tool.name == name) tool,
      ];
      if (only.isEmpty) {
        throw ApiException.badRequest(
          '"tool_choice" names "$name", which is not in "tools".',
          param: 'tool_choice',
        );
      }
      return (only, 'Answer by calling the function $name.');
    }
    return (
      tools,
      choice == 'required' && tools.isNotEmpty
          ? 'Answer by calling at least one of the functions.'
          : '',
    );
  }

  static ApiTool _tool(Object? json, String at) {
    final function = json is Map ? json['function'] : null;
    if (function is! Map) {
      throw ApiException.badRequest(
        'Only tools of type "function" are supported.',
        param: at,
      );
    }
    final name = function['name'];
    if (name is! String || !_toolName.hasMatch(name)) {
      throw ApiException.badRequest(
        'Tool names can use letters, digits, _ and -, up to 64 characters.',
        param: '$at.function.name',
      );
    }
    final description = '${function['description'] ?? ''}';
    return switch (function['parameters']) {
      final Map parameters => ApiTool(
        name: name,
        description: description,
        parameters: parameters.cast(),
      ),
      _ => ApiTool(name: name, description: description),
    };
  }

  static String _formatNote(Object? json) {
    const only =
        'Answer with one valid JSON value only: no other text and no code '
        'fence.';
    if (json is! Map) return '';
    return switch (json['type']) {
      null || 'text' => '',
      'json_object' => only,
      'json_schema' =>
        '$only It has to match this JSON schema:\n${jsonEncode(switch (json['json_schema']) {
          {'schema': final Object schema} => schema,
          _ => const <String, Object?>{},
        })}',
      final type => throw ApiException.badRequest(
        'Unknown response format "$type".',
        param: 'response_format',
      ),
    };
  }

  static List<ApiMessage> _withNote(List<ApiMessage> messages, String note) {
    if (note.isEmpty) return messages;
    final first = messages.first;
    return first.role == 'system'
        ? [
            ApiMessage(role: 'system', text: '${first.text}\n\n$note'),
            ...messages.skip(1),
          ]
        : [ApiMessage(role: 'system', text: note), ...messages];
  }

  static String _effort(Map<String, Object?> body) {
    final nested = body['reasoning'];
    final effort =
        body['reasoning_effort'] ?? (nested is Map ? nested['effort'] : null);
    return switch (effort) {
      null || 'none' || 'minimal' || 'off' => 'off',
      'low' => 'low',
      'medium' || 'high' => 'high',
      'xhigh' || 'max' => 'xhigh',
      _ => throw ApiException.badRequest(
        'Unknown reasoning effort "$effort".',
        param: 'reasoning_effort',
      ),
    };
  }

  static num? _number(Map<String, Object?> body, String key, num min, num max) {
    final value = body[key];
    if (value == null) return null;
    if (value is num && value >= min && value <= max) return value;
    throw ApiException.badRequest(
      '"$key" has to be a number from $min to $max.',
      param: key,
    );
  }

  static List<String> _stops(Object? json) {
    final list = switch (json) {
      null => const <Object?>[],
      final List list => list,
      _ => [json],
    };
    if (list.length > 16 || list.any((stop) => stop is! String)) {
      throw const ApiException.badRequest(
        '"stop" has to be a text or a list of up to 16 texts.',
        param: 'stop',
      );
    }
    return [
      for (final stop in list.cast<String>())
        if (stop.isNotEmpty) stop,
    ];
  }
}
