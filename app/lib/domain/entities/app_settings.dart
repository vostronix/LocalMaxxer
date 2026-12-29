enum ThinkingEffort { off, low, high, xhigh }

/// The most the AI may think before an answer.
enum ThinkingLimit {
  short(1000),
  medium(3000),
  long(12000),
  none(0);

  const ThinkingLimit(this.tokens);

  final int tokens;
}

/// How much the AI may look up online for one answer.
enum ResearchLimit {
  quick(lookups: 4, seconds: 90),
  balanced(lookups: 8, seconds: 240),
  deep(lookups: 16, seconds: 600);

  const ResearchLimit({required this.lookups, required this.seconds});

  final int lookups;
  final int seconds;
}

/// Everything the user can set, saved as `settings.json`.
final class AppSettings {
  const AppSettings({
    this.isOnboarded = false,
    this.isDark = true,
    this.modelId,
    this.variants = const {},
    this.context = 32768,
    this.effort = ThinkingEffort.off,
    this.thinkingLimit = ThinkingLimit.medium,
    this.researchLimit = ResearchLimit.balanced,
    this.useTools = false,
    this.askBeforeActions = true,
    this.workspace,
    this.modelsDir,
    this.isMaxSpeed = true,
    this.isTurbo = true,
    this.idleMinutes = 15,
    this.imageVariant = 'dit',
    this.isApiOn = false,
    this.isApiOpen = false,
    this.apiPort = 8642,
    this.apiKey,
    this.hardware,
    this.benchmark,
    this.plan,
  });

  factory AppSettings.fromJson(Map<String, Object?> json) {
    const base = AppSettings();
    T pick<T extends Enum>(List<T> values, String key, T fallback) =>
        values.asNameMap()[json[key]] ?? fallback;
    Map<String, Object?>? object(String key) =>
        (json[key] as Map?)?.cast<String, Object?>();
    return AppSettings(
      isOnboarded: json['isOnboarded'] == true,
      isDark: json['isDark'] != false,
      modelId: json['modelId'] as String?,
      variants: (json['variants'] as Map?)?.cast<String, String>() ?? const {},
      context: (json['context'] as num?)?.toInt() ?? base.context,
      effort: pick(ThinkingEffort.values, 'effort', base.effort),
      thinkingLimit: pick(
        ThinkingLimit.values,
        'thinkingLimit',
        base.thinkingLimit,
      ),
      researchLimit: pick(
        ResearchLimit.values,
        'researchLimit',
        base.researchLimit,
      ),
      useTools: json['useTools'] == true,
      askBeforeActions: json['askBeforeActions'] != false,
      workspace: json['workspace'] as String?,
      modelsDir: json['modelsDir'] as String?,
      isMaxSpeed: json['isMaxSpeed'] != false,
      isTurbo: json['isTurbo'] != false,
      idleMinutes: (json['idleMinutes'] as num?)?.toInt() ?? base.idleMinutes,
      imageVariant: json['imageVariant'] as String? ?? base.imageVariant,
      isApiOn: json['isApiOn'] == true,
      isApiOpen: json['isApiOpen'] == true,
      apiPort: (json['apiPort'] as num?)?.toInt() ?? base.apiPort,
      apiKey: json['apiKey'] as String?,
      hardware: object('hardware'),
      benchmark: object('benchmark'),
      plan: object('plan'),
    );
  }

  final bool isOnboarded;
  final bool isDark;
  final String? modelId;

  /// The chosen variant of each model.
  final Map<String, String> variants;
  final int context;
  final ThinkingEffort effort;
  final ThinkingLimit thinkingLimit;
  final ResearchLimit researchLimit;
  final bool useTools;
  final bool askBeforeActions;

  /// The folder new chats let the AI work in.
  final String? workspace;
  final String? modelsDir;
  final bool isMaxSpeed;
  final bool isTurbo;
  final int idleMinutes;
  final String imageVariant;

  /// Whether other programs can use the models through the OpenAI API.
  final bool isApiOn;

  /// Whether other devices in the network can do so, too.
  final bool isApiOpen;
  final int apiPort;
  final String? apiKey;

  /// The last scan, as the engine sent it.
  final Map<String, Object?>? hardware;
  final Map<String, Object?>? benchmark;
  final Map<String, Object?>? plan;

  Map<String, Object?> toJson() => {
    'isOnboarded': isOnboarded,
    'isDark': isDark,
    'modelId': modelId,
    'variants': variants,
    'context': context,
    'effort': effort.name,
    'thinkingLimit': thinkingLimit.name,
    'researchLimit': researchLimit.name,
    'useTools': useTools,
    'askBeforeActions': askBeforeActions,
    'workspace': workspace,
    'modelsDir': modelsDir,
    'isMaxSpeed': isMaxSpeed,
    'isTurbo': isTurbo,
    'idleMinutes': idleMinutes,
    'imageVariant': imageVariant,
    'isApiOn': isApiOn,
    'isApiOpen': isApiOpen,
    'apiPort': apiPort,
    'apiKey': apiKey,
    'hardware': hardware,
    'benchmark': benchmark,
    'plan': plan,
  };

  AppSettings copyWith({
    bool? isOnboarded,
    bool? isDark,
    String? modelId,
    Map<String, String>? variants,
    int? context,
    ThinkingEffort? effort,
    ThinkingLimit? thinkingLimit,
    ResearchLimit? researchLimit,
    bool? useTools,
    bool? askBeforeActions,
    String? workspace,
    String? modelsDir,
    bool? isMaxSpeed,
    bool? isTurbo,
    int? idleMinutes,
    String? imageVariant,
    bool? isApiOn,
    bool? isApiOpen,
    int? apiPort,
    String? apiKey,
    Map<String, Object?>? hardware,
    Map<String, Object?>? benchmark,
    Map<String, Object?>? plan,
  }) => AppSettings(
    isOnboarded: isOnboarded ?? this.isOnboarded,
    isDark: isDark ?? this.isDark,
    modelId: modelId ?? this.modelId,
    variants: variants ?? this.variants,
    context: context ?? this.context,
    effort: effort ?? this.effort,
    thinkingLimit: thinkingLimit ?? this.thinkingLimit,
    researchLimit: researchLimit ?? this.researchLimit,
    useTools: useTools ?? this.useTools,
    askBeforeActions: askBeforeActions ?? this.askBeforeActions,
    workspace: workspace ?? this.workspace,
    modelsDir: modelsDir ?? this.modelsDir,
    isMaxSpeed: isMaxSpeed ?? this.isMaxSpeed,
    isTurbo: isTurbo ?? this.isTurbo,
    idleMinutes: idleMinutes ?? this.idleMinutes,
    imageVariant: imageVariant ?? this.imageVariant,
    isApiOn: isApiOn ?? this.isApiOn,
    isApiOpen: isApiOpen ?? this.isApiOpen,
    apiPort: apiPort ?? this.apiPort,
    apiKey: apiKey ?? this.apiKey,
    hardware: hardware ?? this.hardware,
    benchmark: benchmark ?? this.benchmark,
    plan: plan ?? this.plan,
  );
}
