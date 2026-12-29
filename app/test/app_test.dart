import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emberaide/barrel.dart';

import 'fakes/fakes.dart';

Future<String> ask(WidgetTester tester, TestApp app, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pump();
  await tester.pump();
  return app.engine.last('generate')['id']! as String;
}

void main() {
  testWidgets('welcomes, scans and starts a download', (tester) async {
    final app = TestApp(settings: const AppSettings(), downloaded: const {});
    await start(tester, app);
    expect(find.text('Welcome to Emberaide'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Test Chip'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download').first);
    await tester.pump();
    expect(app.models.started, [
      '$qwenModelId/ud_iq2_xxs',
      '$qwenModelId/turbo',
      '$qwenModelId/vision',
    ]);

    await tester.tap(find.text('Continue without a model'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No model yet'), findsOneWidget);
    expect(app.storage.settings.isOnboarded, isTrue);
    await stop(tester);
  });

  testWidgets('streams an answer and saves it', (tester) async {
    final app = TestApp();
    await start(tester, app);
    final id = await ask(tester, app, 'Hello there');
    final request = app.engine.last('generate');
    expect(request['messages'], [
      {'role': 'user', 'content': 'Hello there'},
    ]);
    expect(request['variant'], 'ud_iq2_xxs');
    expect(request['name'], isTrue);

    app.engine
      ..receive({'type': 'tokens', 'id': id, 'text': 'Hmm', 'think': true})
      ..receive({'type': 'tokens', 'id': id, 'text': 'Hi **you**, '})
      ..receive({'type': 'tokens', 'id': id, 'text': 'welcome.'});
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.textContaining('Hi you, welcome.', findRichText: true),
      findsOneWidget,
    );
    expect(find.byTooltip('Stop'), findsOneWidget);

    app.engine
      ..receive({
        'type': 'done',
        'id': id,
        'stats': {'tokens': 4, 'tok_s': 20.0, 'ttft_ms': 500},
      })
      ..receive({'type': 'title', 'id': id, 'text': 'A greeting'});
    await tester.pumpAndSettle();
    expect(find.text('A greeting'), findsNWidgets(2));
    expect(find.byTooltip('Send'), findsOneWidget);
    expect(find.textContaining('20.0 tokens/s'), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
    expect(app.storage.chats.single.messages.last.text, 'Hi **you**, welcome.');
    expect(app.storage.chats.single.title, 'A greeting');
    await stop(tester);
  });

  testWidgets('asks before a tool runs and answers web tools', (tester) async {
    final app = TestApp();
    await start(tester, app);
    await tester.tap(find.text('Tools'));
    await tester.pump();
    final id = await ask(tester, app, 'List my files');
    final agent = app.engine.last('generate')['agent']! as Map;
    expect(agent['bypass'], isFalse);
    expect(agent['workspace'], '/work');

    app.engine
      ..receive({
        'type': 'tool_call',
        'id': id,
        'call': 'c1',
        'name': 'run',
        'kind': 'exec',
        'label': 'Run',
        'args': {'command': 'ls'},
      })
      ..receive({
        'type': 'tool_ask',
        'id': id,
        'call': 'c1',
        'preview': r'$ ls',
      });
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Allow'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.engine.last('tool_decision'), containsPair('allow', true));
    expect(find.text('Allow'), findsNothing);

    app.engine.receive({
      'type': 'tool_exec',
      'id': id,
      'call': 'c2',
      'name': 'browser',
      'args': {'action': 'open', 'url': 'example.com'},
    });
    await tester.pump();
    expect(app.engine.last('tool_output'), containsPair('text', 'page'));

    app.engine.crash();
    await tester.pumpAndSettle();
    expect(find.text('It crashed.'), findsWidgets);
    await stop(tester);
  });

  testWidgets('runs a due job and draws an image', (tester) async {
    final app = TestApp(
      downloaded: const {
        '$qwenModelId/ud_iq2_xxs',
        '$imageModelId/te',
        '$imageModelId/vae',
        '$imageModelId/dit',
      },
      jobs: [
        Job(
          id: 'j1',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          name: 'News',
          prompt: 'Sum up the news',
          isEnabled: true,
          schedule: const Schedule(kind: .interval),
        ),
      ],
    );
    await start(tester, app);
    await tester.pump(const Duration(seconds: 16));
    await tester.pump();
    final run = app.engine.last('generate');
    expect((run['agent']! as Map)['unattended'], isTrue);
    app.engine.receive({'type': 'done', 'id': run['id'], 'stats': {}});
    await tester.pumpAndSettle();
    expect(app.storage.jobs.single.lastStatus, JobStatus.done);
    await tester.pump(const Duration(seconds: 16));
    expect(app.engine.count('generate'), 1);

    await app.cubit.makeImage('a red fox', size: .wide);
    final image = app.engine.last('image');
    expect((image['width'], image['height']), (1344, 768));
    app.engine.receive({
      'type': 'image_done',
      'id': image['id'],
      'path': '/images/new.png',
      'width': 1344,
      'height': 768,
      'ms': 9000,
    });
    await tester.pumpAndSettle();
    expect(app.storage.images.single.prompt, 'a red fox.');
    await stop(tester);
  });

  testWidgets('turns the API server on, off and to another port', (
    tester,
  ) async {
    final app = TestApp();
    final api = app.api as FakeApiRepository;
    await start(tester, app, size: const Size(1280, 2000));
    app.cubit.goNamed(.settings);
    await tester.pumpAndSettle();
    expect(find.text('Base URL'), findsNothing);

    await tester.tap(find.text('OpenAI-compatible API'));
    await tester.pumpAndSettle();
    expect(api.calls, ['start 8642 emberaide-key0 false']);
    expect(find.text('http://127.0.0.1:8642/v1'), findsOneWidget);

    final port = find.widgetWithText(TextField, '8642');
    await tester.enterText(port, '80');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(app.storage.settings.apiPort, 8642);
    await tester.enterText(port, '9000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(api.calls.last, 'start 9000 emberaide-key0 false');

    await tester.tap(find.text('OpenAI-compatible API'));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'stop');
    expect(app.storage.settings.isApiOn, isFalse);
    await stop(tester);
  });
}
