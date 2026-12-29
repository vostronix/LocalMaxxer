import 'dart:convert';

import 'package:emberaide/barrel.dart';

/// Turns the engine's messages into the reply to an [OpenAiRequest].
final class OpenAiReply {
  OpenAiReply({
    required this.id,
    required this.model,
    required this.request,
    DateTime? createdAt,
  }) : _created = (createdAt ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000,
       _filter = StopFilter(request.stops);

  final String id;
  final String model;
  final OpenAiRequest request;
  final int _created;
  StopFilter _filter;
  var _text = '';
  var _reasoning = '';

  /// How much of [_text] was sent as chunks.
  var _sent = 0;
  var _hasStarted = false;

  // What the engine told so far, for a reply that ends at a stop text.
  var _written = 0;
  var _promptTokens = 0;
  var _cachedTokens = 0;

  /// A stop text was reached, so the engine doesn't have to go on.
  bool get isStopped => _filter.isHit;

  /// Stands in for the `done` of an answer that ended at a stop text.
  EngineMessage get stoppedMessage => EngineMessage({
    'type': 'done',
    'stats': {
      'tokens': _written,
      'prompt_tokens': _promptTokens,
      'prefilled_tokens': _cachedTokens,
    },
  });

  /// The chunks for a streaming client. The first one opens the message.
  List<Map<String, Object?>> add(EngineMessage message) {
    if (message.type == 'gen_start') {
      _promptTokens = message.integer('prompt_tokens');
      _cachedTokens = message.integer('prefilled_tokens');
    }
    if (message.type != 'tokens') return const [];
    _written += message.integer('count');
    final text = message.text('text');
    if (message.flag('think')) {
      if (message.flag('redo')) _reasoning = '';
      final piece = _reasoning.isEmpty ? text.trimLeft() : text;
      _reasoning += piece;
      return _chunks({if (piece.isNotEmpty) 'reasoning_content': piece});
    }
    if (message.flag('redo')) {
      // The engine wrote this part again. What was sent can't be taken back,
      // so a stream goes on from the same length.
      _text = '';
      _filter = StopFilter(request.stops);
    }
    _append(_filter.add(text));
    return _chunks(_newText());
  }

  void _append(String text) => _text += _text.isEmpty ? text.trimLeft() : text;

  Map<String, Object?> _newText() {
    if (_text.length <= _sent) return const {};
    final piece = _text.substring(_sent);
    _sent = _text.length;
    return {'content': piece};
  }

  List<Map<String, Object?>> _chunks(Map<String, Object?> delta) => [
    if (delta.isNotEmpty) ...[...open(), _chunk(delta)],
  ];

  /// The chunk every stream starts with, once.
  List<Map<String, Object?>> open() {
    if (_hasStarted) return const [];
    _hasStarted = true;
    return [
      _chunk({'role': 'assistant', 'content': ''}),
    ];
  }

  /// The last chunks of a stream.
  List<Map<String, Object?>> finishStream(EngineMessage done) {
    _append(_filter.finish());
    final calls = _calls(done);
    return [
      ..._chunks(_newText()),
      ...open(),
      if (calls.isNotEmpty)
        _chunk({
          'tool_calls': [
            for (final (index, call) in calls.indexed)
              {'index': index, ...call},
          ],
        }),
      _chunk(const {}, finish: _finishReason(done, calls)),
      if (request.includeUsage)
        {
          ..._head('chat.completion.chunk'),
          'choices': [],
          'usage': _usage(done),
        },
    ];
  }

  /// The whole reply for a client that doesn't stream.
  Map<String, Object?> finish(EngineMessage done) {
    _append(_filter.finish());
    final calls = _calls(done);
    final text = _text.trimRight();
    return {
      ..._head('chat.completion'),
      'choices': [
        {
          'index': 0,
          'message': {
            'role': 'assistant',
            'content': text.isEmpty && calls.isNotEmpty ? null : text,
            'refusal': null,
            if (_reasoning.isNotEmpty)
              'reasoning_content': _reasoning.trimRight(),
            if (calls.isNotEmpty) 'tool_calls': calls,
          },
          'logprobs': null,
          'finish_reason': _finishReason(done, calls),
        },
      ],
      'usage': _usage(done),
    };
  }

  Map<String, Object?> _head(String object) => {
    'id': id,
    'object': object,
    'created': _created,
    'model': model,
  };

  Map<String, Object?> _chunk(Map<String, Object?> delta, {String? finish}) => {
    ..._head('chat.completion.chunk'),
    'choices': [
      {'index': 0, 'delta': delta, 'logprobs': null, 'finish_reason': finish},
    ],
    if (request.includeUsage) 'usage': null,
  };

  List<Map<String, Object?>> _calls(EngineMessage done) {
    final calls = done.data['calls'];
    if (isStopped || calls is! List) return const [];
    return [
      for (final (index, call) in calls.indexed)
        for (final tool in request.request.tools)
          if (call is Map && call['name'] == tool.name)
            {
              'id': 'call_${id.split('-').last}$index',
              'type': 'function',
              'function': {
                'name': tool.name,
                'arguments': jsonEncode(
                  typedArgs(
                    (call['args'] as Map?)?.cast() ?? const {},
                    tool.parameters,
                  ),
                ),
              },
            },
    ];
  }

  String _finishReason(EngineMessage done, List<Object?> calls) {
    if (calls.isNotEmpty) return 'tool_calls';
    if (isStopped) return 'stop';
    final stats = EngineMessage(done.object('stats'));
    final max = request.request.maxTokens;
    final isFull = max != null && stats.integer('tokens') >= max;
    return isFull || stats.flag('context_full') ? 'length' : 'stop';
  }

  static Map<String, Object?> _usage(EngineMessage done) {
    final stats = EngineMessage(done.object('stats'));
    final prompt = stats.integer('prompt_tokens');
    final written = stats.integer('tokens');
    return {
      'prompt_tokens': prompt,
      'completion_tokens': written,
      'total_tokens': prompt + written,
      'prompt_tokens_details': {
        'cached_tokens': stats.integer('prefilled_tokens'),
      },
    };
  }
}
