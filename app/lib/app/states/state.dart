import 'package:emberaide/barrel.dart';

/// What the engine process and its model are doing.
final class EngineState {
  const EngineState({
    this.isRunning = false,
    this.error,
    this.loadedModelId,
    this.isLoading = false,
    this.isImageLoaded = false,
  });

  final bool isRunning;
  final String? error;
  final String? loadedModelId;

  /// A model is being loaded into memory.
  final bool isLoading;

  /// The image model is in memory instead of a chat model.
  final bool isImageLoaded;

  EngineState copyWith({bool? isLoading}) => EngineState(
    isRunning: isRunning,
    error: error,
    loadedModelId: loadedModelId,
    isLoading: isLoading ?? this.isLoading,
    isImageLoaded: isImageLoaded,
  );
}

enum AnswerPhase { starting, loading, reading, looking, thinking, writing }

/// The answer the engine is writing right now.
final class AnswerRun {
  const AnswerRun({
    required this.id,
    required this.chatId,
    this.phase = .starting,
    this.progress,
    this.jobId,
    this.isStopping = false,
  });

  final String id;
  final String chatId;
  final AnswerPhase phase;

  /// From 0 to 1, or `null` when unknown.
  final double? progress;
  final String? jobId;
  final bool isStopping;

  AnswerRun copyWith({
    AnswerPhase? phase,
    double? Function()? progress,
    bool? isStopping,
  }) => AnswerRun(
    id: id,
    chatId: chatId,
    phase: phase ?? this.phase,
    progress: progress == null ? this.progress : progress(),
    jobId: jobId,
    isStopping: isStopping ?? this.isStopping,
  );
}

final class EmberaideAppState extends AppState {
  EmberaideAppState({
    required super.designLanguage,
    super.waitingObjects,
    super.restartCount,
    this.settings = const AppSettings(),
    this.hardware,
    this.benchmark,
    this.plan,
    this.engine = const EngineState(),
    this.downloads = const {},
    this.chats = const [],
    this.openChatId,
    this.answerRun,
    this.skills = const [],
    this.jobs = const [],
    this.images = const [],
    this.imageRun,
    this.apiServer = const ApiServerStatus(),
    this.isApiAnswering = false,
  });

  final AppSettings settings;
  final Hardware? hardware;
  final Benchmark? benchmark;
  final HardwarePlan? plan;
  final EngineState engine;

  /// By [ModelVariant.key].
  final Map<String, DownloadState> downloads;

  /// Newest first.
  final List<Chat> chats;

  /// `null` shows a new, empty chat.
  final String? openChatId;
  final AnswerRun? answerRun;
  final List<Skill> skills;
  final List<Job> jobs;

  /// Newest first.
  final List<GeneratedImage> images;
  final ImageRun? imageRun;
  final ApiServerStatus apiServer;

  /// The engine works for another program.
  final bool isApiAnswering;

  /// The engine does one thing at a time.
  bool get isBusy => answerRun != null || imageRun != null || isApiAnswering;

  Chat? get openChat => chatById(openChatId);

  Chat? chatById(String? id) {
    for (final chat in chats) {
      if (chat.id == id) return chat;
    }
    return null;
  }

  Job? jobById(String? id) {
    for (final job in jobs) {
      if (job.id == id) return job;
    }
    return null;
  }

  DownloadState? download(String model, String variant) =>
      downloads['$model/$variant'];

  /// The versions of [model] that are on this computer.
  List<ModelVariant> downloadedVariants(String model) => [
    for (final download in downloads.values)
      if (download.variant.model == model &&
          !download.variant.isCompanion &&
          download.isDone)
        download.variant,
  ];

  /// Which version of [model] is used, or `null` when none is downloaded.
  ModelVariant? activeVariant(String model) {
    final variants = downloadedVariants(model);
    for (final variant in variants) {
      if (variant.id == settings.variants[model]) return variant;
    }
    return variants.firstOrNull;
  }

  /// The chat model that answers next.
  ModelVariant? get activeModel {
    for (final id in [
      ?settings.modelId,
      qwenModelId,
      deepSeekModelId,
      lfmModelId,
    ]) {
      if (activeVariant(id) case final variant?) return variant;
    }
    return null;
  }

  /// The context for [model], as far as it fits this computer.
  int contextFor(String model) {
    final max = plan?.modelById(model)?.contextMax;
    return max == null || settings.context < max ? settings.context : max;
  }

  /// Whether [model] can look at pictures with what is downloaded.
  bool canSee(String model) => downloads.values.any(
    (d) => d.variant.model == model && d.variant.isVision && d.isDone,
  );

  bool get canMakeImages =>
      (download(imageModelId, 'te')?.isDone ?? false) &&
      (download(imageModelId, 'vae')?.isDone ?? false) &&
      activeImageVariant != null;

  ModelVariant? get activeImageVariant {
    for (final id in {settings.imageVariant, ...imageVariantVram.keys}) {
      if (download(imageModelId, id) case final state? when state.isDone) {
        return state.variant;
      }
    }
    return null;
  }

  @override
  EmberaideAppState copyWith({
    List<Enum>? waitingObjects,
    DesignLanguage? designLanguage,
    int? restartCount,
    AppSettings? settings,
    Hardware? hardware,
    Benchmark? benchmark,
    HardwarePlan? plan,
    EngineState? engine,
    Map<String, DownloadState>? downloads,
    List<Chat>? chats,
    String? Function()? openChatId,
    AnswerRun? Function()? answerRun,
    List<Skill>? skills,
    List<Job>? jobs,
    List<GeneratedImage>? images,
    ImageRun? Function()? imageRun,
    ApiServerStatus? apiServer,
    bool? isApiAnswering,
  }) {
    return EmberaideAppState(
      designLanguage: designLanguage ?? this.designLanguage,
      waitingObjects: waitingObjects ?? this.waitingObjects,
      restartCount: restartCount ?? this.restartCount,
      settings: settings ?? this.settings,
      hardware: hardware ?? this.hardware,
      benchmark: benchmark ?? this.benchmark,
      plan: plan ?? this.plan,
      engine: engine ?? this.engine,
      downloads: downloads ?? this.downloads,
      chats: chats ?? this.chats,
      openChatId: openChatId == null ? this.openChatId : openChatId(),
      answerRun: answerRun == null ? this.answerRun : answerRun(),
      skills: skills ?? this.skills,
      jobs: jobs ?? this.jobs,
      images: images ?? this.images,
      imageRun: imageRun == null ? this.imageRun : imageRun(),
      apiServer: apiServer ?? this.apiServer,
      isApiAnswering: isApiAnswering ?? this.isApiAnswering,
    );
  }
}
