import 'package:emberaide/barrel.dart';

@immutable
final class ApiModelTileData {
  const ApiModelTileData({required this.id, required this.label});

  /// The name programs put in their config file.
  final String id;
  final String label;
}

@immutable
final class SkillTileData {
  const SkillTileData({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;
}

final class SettingsViewModel
    extends CubitViewModel<SettingsCubit, SettingsState> {
  SettingsViewModel(super.cubit);

  EmberaideAppState get _app => cubit.app<EmberaideAppCubit>().state;
  AppSettings get _settings => _app.settings;

  String get lookTitle => 'Look';
  String get darkLabel => 'Dark theme';
  bool get isDark => _settings.isDark;

  String get answersTitle => 'Answers';
  String get toolsLabel => 'Use tools in new chats';
  String get toolsDetail =>
      'The AI can read and change files, run commands and look things up.';
  bool get usesTools => _settings.useTools;

  String get workspaceLabel => 'Folder for new chats';
  String get workspace => _settings.workspace ?? AppTexts.defaultFolder;

  String get thinkingLabel => 'Longest thinking';
  String get thinkingValue => _thinkingName(_settings.thinkingLimit);
  List<ChoiceData<ThinkingLimit>> get thinkingLimits => [
    for (final limit in ThinkingLimit.values)
      ChoiceData(
        value: limit,
        label: _thinkingName(limit),
        detail: limit.tokens == 0 ? null : 'Up to ${limit.tokens} tokens',
        isSelected: limit == _settings.thinkingLimit,
      ),
  ];

  static String _thinkingName(ThinkingLimit limit) => switch (limit) {
    .short => 'Short',
    .medium => 'Medium',
    .long => 'Long',
    .none => 'No limit',
  };

  String get researchLabel => 'Looking things up';
  String get researchValue => _researchName(_settings.researchLimit);
  List<ChoiceData<ResearchLimit>> get researchLimits => [
    for (final limit in ResearchLimit.values)
      ChoiceData(
        value: limit,
        label: _researchName(limit),
        detail: 'Up to ${limit.lookups} lookups',
        isSelected: limit == _settings.researchLimit,
      ),
  ];

  static String _researchName(ResearchLimit limit) => switch (limit) {
    .quick => 'Quick',
    .balanced => 'Balanced',
    .deep => 'Deep',
  };

  String get engineTitle => 'Engine';
  String get maxSpeedLabel => 'Maximum speed';
  String get maxSpeedDetail =>
      'Uses all processor cores. Other apps can get slower.';
  bool get isMaxSpeed => _settings.isMaxSpeed;
  String get turboLabel => 'Turbo';
  String get turboDetail =>
      'Guesses the next words with a small model to answer faster.';
  bool get isTurbo => _settings.isTurbo;
  String get idleLabel => 'Unload the model when idle';
  String get idleValue => _idleName(_settings.idleMinutes);
  List<ChoiceData<int>> get idleTimes => [
    for (final minutes in const [5, 15, 30, 60, 0])
      ChoiceData(
        value: minutes,
        label: _idleName(minutes),
        isSelected: minutes == _settings.idleMinutes,
      ),
  ];

  static String _idleName(int minutes) =>
      minutes == 0 ? 'Never' : 'After $minutes minutes';

  String get apiTitle => 'API server';
  String get apiDescription =>
      'Other programs can use your models as if they were OpenAI. They can\'t '
      'see your chats or use the tools on this PC.';
  String get apiLabel => 'OpenAI-compatible API';
  String get apiStatus {
    if (!isApiOn) return 'Off';
    final server = _app.apiServer;
    return server.error ?? (server.isRunning ? 'Running' : 'Starting');
  }

  bool get isApiOn => _settings.isApiOn;
  bool get isApiFailed => isApiOn && _app.apiServer.error != null;
  String get apiOpenLabel => 'Allow other devices';
  String get apiOpenDetail =>
      'The connection is not encrypted. Turn this on only in a network you '
      'trust.';
  bool get isApiOpen => _settings.isApiOpen;
  String get apiUrlLabel => 'Base URL';
  List<String> get apiUrls => _app.apiServer.urls;
  List<ApiModelTileData> get apiModels => [
    for (final id in cubit.app<EmberaideAppCubit>().apiModels)
      ApiModelTileData(
        id: id,
        label: 'Model name for ${AppTexts.modelName(id)}',
      ),
  ];
  String get apiKeyLabel => 'API key';
  String get apiKey {
    final key = _settings.apiKey ?? '';
    return key.length < 8 ? '' : '${key.substring(0, 8)}${'•' * 12}';
  }

  String get apiPortLabel => 'Port';
  String get copyTooltip => AppTexts.copy;
  String get renewKeyTooltip => 'New key';
  ConfirmData get renewKeyDialog => const ConfirmData(
    title: 'Make a new key?',
    message: 'Programs with the old key can\'t connect anymore.',
    confirmLabel: 'New key',
  );

  String get skillsTitle => 'Skills';
  String get skillsDescription =>
      'Written instructions for the AI. Turn them on under the message field.';
  String get importLabel => 'Add';
  List<SkillTileData> get skills => [
    for (final skill in _app.skills)
      SkillTileData(
        id: skill.id,
        name: skill.name,
        description: skill.description,
      ),
  ];
  String get deleteTooltip => AppTexts.delete;
  ConfirmData removeSkillDialog(SkillTileData skill) => ConfirmData(
    title: 'Delete this skill?',
    message:
        '"${skill.name}" is removed from the app. The file you added it '
        'from stays.',
  );

  String get hardwareTitle => 'Your PC';
  String get scanLabel => 'Scan again';
  bool get isScanning =>
      state.waitingObjects.contains(SettingsWaitingObject.scan);
  List<FactData> get facts => HardwareFacts(_app).build();
}
