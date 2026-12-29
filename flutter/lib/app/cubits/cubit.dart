import 'dart:async';

import 'package:local_maxxer/barrel.dart';

final class LocalMaxxerAppCubit extends LocalMaxxerAppCore
    with ModelActions, ChatActions, ImageActions, JobActions {
  LocalMaxxerAppCubit(
    super.initialState, {
    required super.engineRepository,
    required super.modelRepository,
    required super.storageRepository,
    required super.skillRepository,
    required super.systemRepository,
    required super.webRepository,
    super.restoredNavigation,
  });

  final _subscriptions = <StreamSubscription<Object?>>[];

  @override
  Future<void> setup() async {
    if (!isRestart) await _load();
    _subscriptions.addAll([
      engineRepository.messages.listen(_receive),
      engineRepository.statuses.listen(_engineChanged),
      modelRepository.changes.listen(updateDownload),
    ]);
    if (!isRestart) unawaited(guard(startEngine));
    startSchedule();
    await super.setup();
  }

  Future<void> _load() async {
    await guard(() async {
      final settings = await storageRepository.loadSettings();
      emit(
        state.copyWith(
          settings: settings,
          hardware: _parse(settings.hardware, Hardware.fromJson),
          benchmark: _parse(settings.benchmark, Benchmark.fromJson),
          plan: _parse(settings.plan, HardwarePlan.fromJson),
          chats: await storageRepository.loadChats(),
          jobs: await storageRepository.loadJobs(),
          images: await storageRepository.loadImages(),
          skills: await skillRepository.loadSkills(),
        ),
      );
    });
    await guard(openModels);
  }

  static T? _parse<T>(
    Map<String, Object?>? json,
    T Function(Map<String, Object?> json) parse,
  ) => json == null ? null : parse(json);

  @override
  void onSetupCompleted() {
    super.onSetupCompleted();
    if (!state.settings.isOnboarded) goNamed(.welcome);
  }

  void _receive(EngineMessage message) {
    if (receiveChatMessage(message) || receiveImageMessage(message)) return;
    switch (message.type) {
      case 'model_state':
        final isLoaded = message.flag('loaded');
        emit(
          state.copyWith(
            engine: EngineState(
              isRunning: true,
              loadedModelId: isLoaded ? message.textOrNull('model') : null,
              isImageLoaded: message.flag('image'),
            ),
          ),
        );
      case 'load_start':
        emit(state.copyWith(engine: state.engine.copyWith(isLoading: true)));
      case 'error' when message.id == null:
        emit(state.copyWith(engine: state.engine.copyWith(isLoading: false)));
        showMessage(message.text('message'), type: .error);
    }
  }

  void _engineChanged(EngineProcessStatus status) {
    emit(
      state.copyWith(
        engine: EngineState(isRunning: status.isRunning, error: status.error),
      ),
    );
    if (status.isRunning) {
      engineRepository.send({'type': 'hello'});
      return sendIdleTime();
    }
    final error = status.error ?? AppTexts.engineOff;
    abortAnswer(error);
    abortImage(error);
  }

  void toggleTheme() =>
      updateSettings(state.settings.copyWith(isDark: !state.settings.isDark));

  void completeOnboarding() {
    updateSettings(state.settings.copyWith(isOnboarded: true));
    goNamed(.chat);
  }

  Future<void> importSkills() => guard(() async {
    for (final path in await systemRepository.pickSkillFiles()) {
      await skillRepository.importSkill(path);
    }
    emit(state.copyWith(skills: await skillRepository.loadSkills()));
  });

  Future<void> removeSkill(Skill skill) => guard(() async {
    await skillRepository.removeSkill(skill);
    emit(state.copyWith(skills: await skillRepository.loadSkills()));
  });

  void copyText(String text) {
    unawaited(guard(() => systemRepository.copyText(text)));
    showMessage(AppTexts.copied);
  }

  void openLink(String url) =>
      unawaited(guard(() => systemRepository.openLink(url)));

  void openPath(String path) =>
      unawaited(guard(() => systemRepository.openPath(path)));

  /// Saves and stops everything before the app closes.
  Future<void> shutDown() async {
    await saveChats();
    await guard(engineRepository.stop);
  }

  @override
  Future<void> close() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    return super.close();
  }
}
