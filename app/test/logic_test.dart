import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:emberaide/barrel.dart';

AnswerBuilder builder({bool usesTools = true}) => AnswerBuilder(
  ChatMessage(
    role: .assistant,
    text: '',
    createdAt: DateTime(2026),
    isLive: true,
    usesTools: usesTools,
  ),
);

void main() {
  group('AnswerBuilder', () {
    test('keeps text and tools in order', () {
      final answer = builder();
      for (final message in <Map<String, Object?>>[
        {'type': 'tokens', 'text': 'Let me look. '},
        {'type': 'tool_prep', 'state': 'start'},
        {'type': 'turn_end', 'calls': 1},
        {'type': 'tool_call', 'call': 'a', 'name': 'read', 'label': 'Read'},
        {'type': 'tool_result', 'call': 'a', 'ok': true, 'model': 'text'},
        {'type': 'tokens', 'text': 'Found it.'},
      ]) {
        answer.add(EngineMessage(message));
      }
      answer.finish();
      final message = answer.build();
      expect(message.text, 'Let me look. Found it.');
      expect(message.steps.map((s) => s.text ?? s.name), [
        'Let me look. ',
        'read',
        'Found it.',
      ]);
      const prompt = PromptBuilder(
        canSee: false,
        canUseTools: true,
        pictures: {},
      );
      expect(prompt.build([message]), [
        {
          'role': 'assistant',
          'content': 'Let me look.',
          'tool_calls': [
            {'name': 'read', 'args': <String, Object?>{}},
          ],
        },
        {'role': 'tool', 'content': 'text'},
        {'role': 'assistant', 'content': 'Found it.'},
      ]);
    });

    test('takes back text on redo and retry', () {
      final answer = builder()
        ..add(const EngineMessage({'type': 'tokens', 'text': 'wrong'}))
        ..add(
          const EngineMessage({'type': 'tokens', 'text': 'ok', 'redo': true}),
        );
      expect(answer.build().text, 'ok');
      answer.add(
        const EngineMessage({'type': 'turn_end', 'retry': true, 'note': 'No'}),
      );
      expect(answer.build().text, '');
      expect(answer.build().notes.single.said, 'ok');
    });

    test('stops open tools when it ends', () {
      final answer = builder()
        ..add(const EngineMessage({'type': 'tool_call', 'call': 'a'}))
        ..finish(isCancelled: true);
      expect(answer.build().steps.single.status, StepStatus.error);
    });
  });

  test('a chat survives saving', () {
    final chat = Chat(
      id: 'c',
      title: 'T',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026, 2),
      messages: [builder().build().copyWith(text: 'half')],
    );
    final json = jsonDecode(jsonEncode(chat.toJson())) as Map;
    final copy = Chat.fromJson(json.cast());
    expect(copy.updatedAt, chat.updatedAt);
    expect(copy.messages.single.text, 'half');
    expect(copy.messages.single.isLive, isFalse);
    expect(copy.messages.single.isCancelled, isTrue);
  });

  test('FrameReader joins split messages', () {
    List<int> frame(Object json) {
      final body = utf8.encode(jsonEncode(json));
      final head = ByteData(4)..setUint32(0, body.length, Endian.little);
      return [...head.buffer.asUint8List(), ...body];
    }

    final bytes = [
      ...frame({'type': 'a', 'text': 'ü'}),
      ...frame({'type': 'b'}),
    ];
    for (var size = 1; size <= bytes.length; size++) {
      final reader = FrameReader(maxLength: 1000);
      final types = [
        for (var i = 0; i < bytes.length; i += size)
          for (final message in reader.add(bytes.skip(i).take(size).toList()))
            message['type'],
      ];
      expect(types, ['a', 'b'], reason: 'chunks of $size');
    }
    expect(
      () => FrameReader(maxLength: 10).add([255, 0, 0, 0]),
      throwsFormatException,
    );
  });

  group('Schedule', () {
    final friday = DateTime(2026, 1, 30, 12);

    test('finds the next run', () {
      const daily = Schedule(minuteOfDay: 9 * 60);
      expect(daily.next(friday), DateTime(2026, 1, 31, 9));
      expect(
        daily.copyWith(weekdays: {DateTime.monday}).next(friday),
        DateTime(2026, 2, 2, 9),
      );
      expect(
        daily.copyWith(kind: .monthly, dayOfMonth: 31).next(DateTime(2026, 2)),
        DateTime(2026, 2, 28, 9),
      );
    });

    test('skips what was missed long ago', () {
      final job = Job(
        id: 'j',
        createdAt: DateTime(2026),
        prompt: 'x',
        isEnabled: true,
        schedule: const Schedule(minuteOfDay: 9 * 60),
      );
      expect(job.nextRun(friday), DateTime(2026, 1, 31, 9));
      expect(
        job.copyWith(lastRunAt: DateTime(2026, 1, 29, 9)).nextRun(friday),
        DateTime(2026, 1, 30, 9),
      );
    });
  });

  test('ModelTier follows the RAM', () {
    expect(ModelTier.forRam(15.4).ramGb, 16);
    expect(ModelTier.forRam(4).ramGb, 8);
    for (final tier in ModelTier.all) {
      for (final pick in tier.picks) {
        expect(
          modelCatalog.any(
            (v) => v.model == pick.model && v.id == pick.variant,
          ),
          isTrue,
          reason: '$pick',
        );
      }
    }
  });

  test('WebPage reads text and links', () {
    final page = WebPage.fromHtml(
      Uri.parse('https://duckduckgo.com/html/'),
      '<html><head><title>A &amp; B</title><style>p{}</style></head><body>'
      '<script>bad()</script><p>One&nbsp;line</p><div>Two</div>'
      '<a class="x" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fa.org%2F">'
      '<b>A</b> site</a><a href="javascript:x()">no</a></body></html>',
    );
    expect(page.title, 'A & B');
    expect(page.text, startsWith('One line\nTwo'));
    expect(page.text, isNot(contains('bad')));
    expect(page.links.single.label, 'A site');
    expect('${page.links.single.url}', 'https://a.org/');
  });

  test('SkillText reads the front matter', () {
    final skill = SkillText.parse(
      '---\nname: "My skill"\ndescription: >\n  Does a\n  thing\n---\n# Hi\nDo.',
    );
    expect(skill.nameFor('/x/SKILL.md'), 'My skill');
    expect(skill.description, 'Does a thing');
    expect(skill.body, '# Hi\nDo.');
    expect(SkillText.parse('Do.').nameFor('/a/poet/SKILL.md'), 'poet');
  });

  test('fitTiles makes whole tiles within the limits', () {
    for (final (w, h) in [(10, 10), (4000, 3000), (9000, 20), (640, 480)]) {
      final (width, height) = DesktopSystemRepository.fitTiles(w, h);
      expect(width % 32 + height % 32, 0);
      expect(width * height ~/ 1024, inInclusiveRange(1, 512));
    }
  });

  test('highlightCode keeps every character', () {
    const code = 'final x = "a // b"; // note\nreturn 42;';
    final pieces = highlightCode(code, 'dart');
    expect(pieces.map((piece) => piece.$1).join(), code);
    expect(pieces, contains(('// note', CodeKind.comment)));
    expect(pieces, contains(('"a // b"', CodeKind.string)));
  });

  group('files', () {
    late Directory dir;
    late AppPaths paths;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('emberaide-test');
      paths = AppPaths(profileDir: dir.path);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('folders with the old name are used until there are new ones', () {
      final current = '${dir.path}/Emberaide';
      final old = '${dir.path}/LocalMaxxer';
      String pick() =>
          AppPaths.preferUsed(current, old, content: 'settings.json');
      expect(pick(), current);
      File('$old/settings.json').createSync(recursive: true);
      Directory(current).createSync();
      expect(pick(), old);
      File('$current/settings.json').createSync();
      expect(pick(), current);
    });

    test('storage saves, loads and keeps damaged files', () async {
      final storage = FileStorageRepository(paths);
      expect((await storage.loadSettings()).isOnboarded, isFalse);
      await Future.wait([
        storage.saveSettings(const AppSettings(context: 1)),
        storage.saveSettings(const AppSettings(context: 4096)),
      ]);
      expect((await storage.loadSettings()).context, 4096);
      File('${dir.path}/chats.json').writeAsStringSync('{broken');
      expect(await storage.loadChats(), isEmpty);
      expect(
        dir.listSync().any((file) => file.path.contains('chats.json.damaged')),
        isTrue,
      );
    });

    test('skills are imported and removed', () async {
      final skills = FileSkillRepository(paths);
      final file = File('${dir.path}/tidy.md')
        ..writeAsStringSync('# Tidy up\n\nKeep things tidy.');
      final skill = await skills.importSkill(file.path);
      expect((skill.id, skill.description), ('tidy-up', 'Keep things tidy.'));
      expect(await skills.loadSkills(), hasLength(1));
      await skills.removeSkill(skill);
      expect(await skills.loadSkills(), isEmpty);
      expect(file.existsSync(), isTrue);
    });

    test('models: partial, complete and removed files', () async {
      const variant = ModelVariant(
        model: 'm',
        id: 'v',
        label: '',
        note: '',
        repo: '',
        revision: '',
        dir: 'd',
        files: [],
      );
      expect(variant.totalBytes, 0);
      final models = HelperModelRepository(paths);
      final target = modelCatalog.firstWhere((v) => v.isDrafter);
      final folder = Directory('${dir.path}/models/${target.model}/turbo')
        ..createSync(recursive: true);
      File('${folder.path}/config.json.part')
          .writeAsBytesSync(List.filled(9, 1));
      final other = File('${folder.path}/mine.txt')..writeAsStringSync('keep');
      Future<DownloadState> read() async =>
          (await models.open('${dir.path}/models'))
              .firstWhere((download) => download.variant == target);
      final state = await read();
      expect((state.status, state.doneBytes), (DownloadStatus.paused, 9));
      await models.remove(target);
      expect((await read()).status, DownloadStatus.missing);
      expect(other.existsSync(), isTrue);
    });
  });
}
