import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:emberaide/barrel.dart';

import 'fakes/fakes.dart';

const _key = 'emberaide-test-key';
const _ask = {
  'messages': [
    {'role': 'user', 'content': 'Hi'},
  ],
};

/// The real server and app cubit, with a played engine.
final class _Setup {
  final app = TestApp(
    settings: const AppSettings(isOnboarded: true, apiKey: _key),
    downloaded: const {'$qwenModelId/ud_iq2_xxs', '$qwenModelId/vision'},
  )..api = HttpApiRepository();
  late Uri base;

  FakeEngineRepository get engine => app.engine;

  Future<void> start() async {
    app.create(EmberaideAppState(designLanguage: .material), null);
    await until(() => app.cubit.isSetupCompleted);
    final status = await app.api.start(
      port: 0,
      key: _key,
      isOpenToNetwork: false,
      handler: app.cubit,
    );
    base = Uri.parse(status.urls.single);
  }

  Future<void> until(bool Function() isTrue) async {
    for (var i = 0; !isTrue(); i++) {
      if (i > 400) fail('Waited too long.');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Future<HttpClientResponse> open(
    HttpClient client,
    String path, {
    Object? body,
    String key = _key,
  }) async {
    final request = await client.openUrl(
      body == null ? 'GET' : 'POST',
      Uri.parse('$base$path'),
    );
    request.headers.set('Authorization', 'Bearer $key');
    if (body != null) request.write(body is String ? body : jsonEncode(body));
    return request.close();
  }

  Future<(int, String)> call(
    String path, {
    Object? body,
    String key = _key,
  }) async {
    final client = HttpClient();
    final response = await open(client, path, body: body, key: key);
    final text = await utf8.decodeStream(response);
    client.close();
    return (response.statusCode, text);
  }

  /// Waits for the [number]th request to reach the engine.
  Future<Map<String, Object?>> request([int number = 1]) async {
    await until(() => engine.count('generate') >= number);
    return engine.last('generate');
  }

  void say(Object? id, String text, {bool think = false, bool redo = false}) =>
      engine.receive({
        'type': 'tokens',
        'id': id,
        'text': text,
        'count': 1,
        'think': think,
        'redo': redo,
      });

  void done(Object? id, {List<Object?> calls = const []}) => engine.receive({
    'type': 'done',
    'id': id,
    'calls': calls,
    'stats': {'tokens': 3, 'prompt_tokens': 10, 'prefilled_tokens': 4},
  });
}

List<Map<String, Object?>> _events(String text) => [
  for (final line in const LineSplitter().convert(text))
    if (line.startsWith('data: {'))
      (jsonDecode(line.substring(6)) as Map).cast(),
];

Map<String, Object?> _delta(Map<String, Object?> event) =>
    (((event['choices']! as List).first as Map)['delta'] as Map).cast();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Setup api;

  setUp(() async {
    // The test binding replaces the HTTP client with one that never connects.
    HttpOverrides.global = null;
    api = _Setup();
    await api.start();
  });
  tearDown(() async {
    await api.app.cubit.shutDown();
    await api.app.cubit.close();
  });

  test('needs the key', () async {
    for (final key in ['', 'emberaide-test-kez', '${_key}x']) {
      final (status, text) = await api.call('/models', key: key);
      expect(status, 401);
      expect(text, contains('invalid_api_key'));
    }
  });

  test('lists the downloaded chat models', () async {
    final (status, text) = await api.call('/models');
    expect(status, 200);
    final data = (jsonDecode(text) as Map)['data'] as List;
    expect([for (final model in data) (model as Map)['id']], [qwenModelId]);
    expect((await api.call('/models/nope')).$1, 404);
    expect((await api.call('/nope')).$1, 404);
  });

  test('refuses bad requests without asking the engine', () async {
    for (final (body, status) in [
      ('{broken', 400),
      ({'messages': <Object>[]}, 400),
      ({..._ask, 'temperature': 9}, 400),
      ({..._ask, 'n': 2}, 400),
      ({..._ask, 'model': 'gpt-5'}, 404),
      (
        {
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image_url',
                  'image_url': {'url': 'http://192.168.0.1/x.png'},
                },
              ],
            },
          ],
        },
        400,
      ),
    ]) {
      expect((await api.call('/chat/completions', body: body)).$1, status);
    }
    expect(api.engine.count('generate'), 0);
  });

  test('answers at once', () async {
    final reply = api.call(
      '/chat/completions',
      body: {
        ..._ask,
        'model': qwenModelId,
        'max_tokens': 50,
        'temperature': 0,
        'reasoning_effort': 'low',
      },
    );
    final request = await api.request();
    expect(request['client'], isTrue);
    expect(request['messages'], [
      {'role': 'user', 'content': 'Hi'},
    ]);
    expect(
      (request['max_tokens'], request['temperature'], request['effort']),
      (50, 0.0, 'low'),
    );
    expect(api.app.cubit.state.isBusy, isTrue);
    api
      ..say(request['id'], 'Hmm.', think: true)
      ..say(request['id'], 'Wrong')
      ..say(request['id'], 'Hello', redo: true)
      ..say(request['id'], ' you.')
      ..done(request['id']);
    final (status, text) = await reply;
    expect(status, 200);
    final json = jsonDecode(text) as Map;
    final choice = (json['choices'] as List).single as Map;
    expect(choice['finish_reason'], 'stop');
    expect((choice['message'] as Map)['content'], 'Hello you.');
    expect((choice['message'] as Map)['reasoning_content'], 'Hmm.');
    expect((json['usage'] as Map)['total_tokens'], 13);
    await api.until(() => !api.app.cubit.state.isBusy);
    expect(api.app.cubit.state.chats, isEmpty);
  });

  test('streams, and ends at a stop text', () async {
    final reply = api.call(
      '/chat/completions',
      body: {
        ..._ask,
        'stream': true,
        'stop': 'END',
        'stream_options': {'include_usage': true},
      },
    );
    final id = (await api.request())['id'];
    api
      ..say(id, 'One E')
      ..say(id, 'N')
      ..say(id, 'D two');
    final (_, text) = await reply;
    final events = _events(text);
    expect(_delta(events.first)['role'], 'assistant');
    expect(
      [
        for (final event in events)
          if ((event['choices']! as List).isNotEmpty)
            _delta(event)['content'] ?? '',
      ].join(),
      'One ',
    );
    expect(events.last['usage'], isNotNull);
    expect(text, endsWith('data: [DONE]\n\n'));
    expect(api.engine.last('cancel')['id'], id);
    // The next request waits until the engine really stopped.
    expect(api.app.cubit.state.isApiAnswering, isTrue);
    api.done(id);
    await api.until(() => !api.app.cubit.state.isApiAnswering);
  });

  test('passes tools on and gives their arguments types', () async {
    final reply = api.call(
      '/chat/completions',
      body: {
        ..._ask,
        'tools': [
          {
            'type': 'function',
            'function': {
              'name': 'add',
              'parameters': {
                'type': 'object',
                'properties': {
                  'a': {'type': 'integer'},
                  'note': {'type': 'string'},
                  'tags': {'type': 'array'},
                },
              },
            },
          },
        ],
      },
    );
    final request = await api.request();
    expect(((request['tools']! as List).single as Map)['name'], 'add');
    api.done(
      request['id'],
      calls: [
        {
          'name': 'add',
          'args': {'a': '5', 'note': '7', 'tags': '["x"]'},
        },
      ],
    );
    final choice =
        ((jsonDecode((await reply).$2) as Map)['choices'] as List).single
            as Map;
    expect(choice['finish_reason'], 'tool_calls');
    final message = choice['message'] as Map;
    expect(message['content'], isNull);
    final call = (message['tool_calls'] as List).single as Map;
    expect(jsonDecode((call['function'] as Map)['arguments'] as String), {
      'a': 5,
      'note': '7',
      'tags': ['x'],
    });
  });

  test('gives images to the engine', () async {
    final reply = api.call(
      '/chat/completions',
      body: {
        'messages': [
          {
            'role': 'user',
            'content': [
              {'type': 'text', 'text': 'What is it? <|image_pad|>'},
              {
                'type': 'image_url',
                'image_url': {'url': 'data:image/png;base64,BwgJ'},
              },
            ],
          },
        ],
      },
    );
    final request = await api.request();
    expect(api.engine.last('picture')['key'], 'p7');
    expect(request['messages'], [
      {
        'role': 'user',
        'content': 'What is it? \n<|image_pad|>',
        'images': [
          {'key': 'p7', 'w': 32, 'h': 32},
        ],
      },
    ]);
    api.done(request['id']);
    expect((await reply).$1, 200);
  });

  test('gives images from tools to the engine', () async {
    final reply = api.call(
      '/chat/completions',
      body: {
        'messages': [
          {'role': 'user', 'content': 'Look at x.png'},
          {
            'role': 'assistant',
            'tool_calls': [
              {
                'id': 'c1',
                'type': 'function',
                'function': {'name': 'read_file', 'arguments': '{}'},
              },
            ],
          },
          {
            'role': 'tool',
            'tool_call_id': 'c1',
            'content': [
              {
                'type': 'image_url',
                'image_url': {'url': 'data:image/png;base64,BwgJ'},
              },
            ],
          },
        ],
      },
    );
    final request = await api.request();
    expect((request['messages']! as List).last, {
      'role': 'tool',
      'content': '<|image_pad|>',
      'images': [
        {'key': 'p7', 'w': 32, 'h': 32},
      ],
    });
    api.done(request['id']);
    expect((await reply).$1, 200);
  });

  test('requests wait in line', () async {
    final first = api.call('/chat/completions', body: _ask);
    final firstId = (await api.request())['id'];
    final second = api.call('/chat/completions', body: _ask);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(api.engine.count('generate'), 1);
    api
      ..say(firstId, 'A')
      ..done(firstId);
    expect((await first).$2, contains('"content":"A"'));
    final secondId = (await api.request(2))['id'];
    api
      ..say(secondId, 'B')
      ..done(secondId);
    expect((await second).$2, contains('"content":"B"'));
  });

  test('stops when the other program goes away', () async {
    final client = HttpClient();
    unawaited(
      api
          .open(client, '/chat/completions', body: _ask)
          .then((_) {}, onError: (Object _) {}),
    );
    final id = (await api.request())['id'];
    client.close(force: true);
    await api.until(() => api.engine.count('cancel') == 1);
    expect(api.engine.last('cancel')['id'], id);
    // While the model loads the engine misses it, so it is told again.
    api.engine.receive({'type': 'gen_start', 'id': id});
    expect(api.engine.count('cancel'), 2);
    api.engine.receive({'type': 'done', 'id': id, 'cancelled': true});
    await api.until(() => !api.app.cubit.state.isBusy);
  });

  test('tells about errors of the engine', () async {
    final tooLong = api.call('/chat/completions', body: _ask);
    api.engine.receive({
      'type': 'error',
      'id': (await api.request())['id'],
      'message': 'more than the context length of 5 tokens',
    });
    final (status, text) = await tooLong;
    expect((status, text.contains('context_length_exceeded')), (400, true));

    final crashed = api.call('/chat/completions', body: _ask);
    await api.request(2);
    api.engine.crash();
    expect((await crashed).$1, 503);
    await api.until(() => !api.app.cubit.state.isBusy);
  });

  test('a port that is taken is an error, not a crash', () async {
    final other = HttpApiRepository();
    final status = await other.start(
      port: api.base.port,
      key: _key,
      isOpenToNetwork: false,
      handler: api.app.cubit,
    );
    expect(status.isRunning, isFalse);
    expect(status.error, isNotEmpty);
  });

  test('keys are long and different', () {
    final keys = {for (var i = 0; i < 20; i++) HttpApiRepository().createKey()};
    expect(keys, hasLength(20));
    expect(keys.every((key) => key.length > 40), isTrue);
  });
}
