import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:emberaide/barrel.dart';

/// Plays the engine: records what is sent, and answers what a test tells it.
final class FakeEngineRepository implements EngineRepository {
  final _messages = StreamController<EngineMessage>.broadcast(sync: true);
  final _statuses = StreamController<EngineProcessStatus>.broadcast(sync: true);
  final sent = <Map<String, Object?>>[];

  @override
  Stream<EngineMessage> get messages => _messages.stream;

  @override
  Stream<EngineProcessStatus> get statuses => _statuses.stream;

  @override
  Future<void> start({
    required String modelsDir,
    required bool isMaxSpeed,
  }) async => _statuses.add(const EngineProcessStatus(isRunning: true));

  void crash() => _statuses.add(
    const EngineProcessStatus(isRunning: false, error: 'It crashed.'),
  );

  @override
  Future<void> stop() async {}

  @override
  bool send(Map<String, Object?> message) {
    sent.add(message);
    return true;
  }

  Map<String, Object?> last(String type) =>
      sent.lastWhere((message) => message['type'] == type);

  int count(String type) => sent.where((m) => m['type'] == type).length;

  void receive(Map<String, Object?> message) =>
      _messages.add(EngineMessage(message));

  static const hardware = {
    'cpu': {'brand': 'Test Chip', 'physical_cores': 8},
    'ram': {'installed_gb': 16, 'total_gb': 15.4, 'type': 'DDR5'},
    'gpus': <Object>[],
  };

  @override
  Future<EngineMessage> request(
    Map<String, Object?> message, {
    required String answer,
    void Function(EngineMessage message)? onProgress,
    Duration timeout = Duration.zero,
  }) async => EngineMessage({
    'type': answer,
    'hw': hardware,
    'plan': {
      'models': [
        {'id': qwenModelId, 'context_max': 16384},
      ],
      'tier': {'headline': 'A good PC for AI.'},
    },
    'bench': {
      'ram': {'read_gbs': 50},
    },
  });
}

final class FakeModelRepository implements ModelRepository {
  FakeModelRepository({this.downloaded = const {}});

  final Set<String> downloaded;
  final started = <String>[];
  final _changes = StreamController<DownloadState>.broadcast(sync: true);

  @override
  Stream<DownloadState> get changes => _changes.stream;

  @override
  String get defaultDir => '/models';

  @override
  Future<List<DownloadState>> open(String modelsDir) async => [
    for (final variant in modelCatalog)
      DownloadState(
        variant: variant,
        status: downloaded.contains(variant.key) ? .done : .missing,
      ),
  ];

  @override
  Future<void> download(ModelVariant variant) async {
    started.add(variant.key);
    _changes.add(DownloadState(variant: variant, status: .downloading));
  }

  void finish(ModelVariant variant) =>
      _changes.add(DownloadState(variant: variant, status: .done));

  @override
  Future<void> pause(ModelVariant variant) async {}

  @override
  Future<void> remove(ModelVariant variant) async =>
      _changes.add(DownloadState(variant: variant));
}

final class FakeStorageRepository implements StorageRepository {
  FakeStorageRepository({
    this.settings = const AppSettings(isOnboarded: true),
    this.chats = const [],
    this.jobs = const [],
  });

  AppSettings settings;
  List<Chat> chats;
  List<Job> jobs;
  List<GeneratedImage> images = [];

  @override
  Future<AppSettings> loadSettings() async => settings;
  @override
  Future<void> saveSettings(AppSettings settings) async =>
      this.settings = settings;
  @override
  Future<List<Chat>> loadChats() async => chats;
  @override
  Future<void> saveChats(List<Chat> chats) async => this.chats = chats;
  @override
  Future<List<Job>> loadJobs() async => jobs;
  @override
  Future<void> saveJobs(List<Job> jobs) async => this.jobs = jobs;
  @override
  Future<List<GeneratedImage>> loadImages() async => images;
  @override
  Future<void> saveImages(List<GeneratedImage> images) async =>
      this.images = images;
}

final class FakeSkillRepository implements SkillRepository {
  @override
  Future<List<Skill>> loadSkills() async => const [
    Skill(
      id: 'poet',
      name: 'Poet',
      description: 'Writes in rhymes',
      text: 'Always rhyme.',
      dir: '/skills/poet',
      hasExtras: false,
    ),
  ];
  @override
  Future<Skill> importSkill(String path) async => (await loadSkills()).first;
  @override
  Future<void> removeSkill(Skill skill) async {}
}

final class FakeSystemRepository implements SystemRepository {
  final copied = <String>[];

  @override
  Future<String?> pickFolder({String? initial}) async => '/work/project';
  @override
  Future<List<String>> pickFiles() async => const ['/work/notes.txt'];
  @override
  Future<List<String>> pickSkillFiles() async => const [];
  @override
  Future<Attachment> readAttachment(String path) async => Attachment(
    id: 'a1',
    name: path.split('/').last,
    path: path,
    kind: .text,
    bytes: 5,
    text: 'notes',
  );
  @override
  Future<Picture?> readPicture(Attachment attachment) async =>
      Picture(key: attachment.id, width: 32, height: 32, rgbBase64: '');
  @override
  Future<Picture?> decodePicture(Uint8List bytes) async => bytes.isEmpty
      ? null
      : Picture(key: 'p${bytes.first}', width: 32, height: 32, rgbBase64: '');
  @override
  Future<String> prepareWorkspace(String? folder) async => folder ?? '/work';
  @override
  Future<String> newImagePath(String prompt) async => '/images/new.png';
  @override
  Future<String> prepareLatentPath(String imagePath) async => '/latents/x.lat';
  @override
  Future<bool> fileExists(String path) async => true;
  @override
  Future<void> deleteFile(String path) async {}
  @override
  Future<void> openPath(String path) async {}
  @override
  Future<void> openLink(String url) async {}
  @override
  Future<void> copyText(String text) async => copied.add(text);
}

final class FakeWebRepository implements WebRepository {
  @override
  Future<ToolOutput> run(String name, Map<String, Object?> args) async =>
      ToolOutput(isOk: true, text: 'page', title: 'Opened ${args['url']}');
}

final class FakeApiRepository implements ApiRepository {
  final calls = <String>[];

  @override
  Future<ApiServerStatus> start({
    required int port,
    required String key,
    required bool isOpenToNetwork,
    required ApiHandler handler,
  }) async {
    calls.add('start $port $key $isOpenToNetwork');
    return ApiServerStatus(
      isRunning: true,
      urls: ['http://127.0.0.1:$port/v1'],
    );
  }

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  String createKey() => 'emberaide-key${calls.length}';
}

final class TestApp {
  TestApp({
    AppSettings settings = const AppSettings(isOnboarded: true),
    List<Chat> chats = const [],
    List<Job> jobs = const [],
    Set<String> downloaded = const {'$qwenModelId/ud_iq2_xxs'},
  }) : storage = FakeStorageRepository(
         settings: settings,
         chats: chats,
         jobs: jobs,
       ),
       models = FakeModelRepository(downloaded: downloaded);

  final engine = FakeEngineRepository();
  final system = FakeSystemRepository();
  ApiRepository api = FakeApiRepository();
  final FakeStorageRepository storage;
  final FakeModelRepository models;
  late EmberaideAppCubit cubit;

  EmberaideAppCubit create(
    EmberaideAppState state,
    RestoredNavigation? restoredNavigation,
  ) => cubit = EmberaideAppCubit(
    state,
    engineRepository: engine,
    modelRepository: models,
    storageRepository: storage,
    skillRepository: FakeSkillRepository(),
    systemRepository: system,
    webRepository: FakeWebRepository(),
    apiRepository: api,
    restoredNavigation: restoredNavigation,
  );
}

Future<void> start(
  WidgetTester tester,
  TestApp app, {
  Size size = const Size(1280, 860),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    createApp(designLanguage: .material, createCubit: app.create),
  );
  await tester.pumpAndSettle();
}

/// Removes the app and lets its timers run out.
Future<void> stop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}
