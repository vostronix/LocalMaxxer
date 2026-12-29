import 'dart:async';

import 'package:local_maxxer/barrel.dart';

/// Hardware scan, downloads, and loading models into memory.
base mixin ModelActions on LocalMaxxerAppCore {
  /// Looks at the hardware, measures it and gets the engine's plan.
  /// [onProgress] is called with values from 0 to 1.
  Future<void> scanHardware({
    void Function(double progress)? onProgress,
  }) async {
    final probe = await engineRepository.request({
      'type': 'probe',
    }, answer: 'probe_result');
    final hardware = Hardware.fromJson(probe.object('hw'));
    emit(
      state.copyWith(
        hardware: hardware,
        plan: HardwarePlan.fromJson(probe.object('plan')),
      ),
    );
    final bench = await engineRepository.request(
      {'type': 'bench'},
      answer: 'bench_result',
      onProgress: (message) {
        if (message.type == 'bench_progress') {
          onProgress?.call(message.number('progress').clamp(0, 1));
        }
      },
    );
    final benchmark = Benchmark.fromJson(bench.object('bench'));
    final plan = HardwarePlan.fromJson(bench.object('plan'));
    emit(state.copyWith(benchmark: benchmark, plan: plan));
    updateSettings(
      state.settings.copyWith(
        hardware: hardware.json,
        benchmark: benchmark.json,
        plan: plan.json,
      ),
    );
  }

  /// Chooses [variant] for its model and uses that model from now on.
  void selectModel(ModelVariant variant) {
    updateSettings(
      state.settings.copyWith(
        modelId: variant.model,
        variants: {...state.settings.variants, variant.model: variant.id},
      ),
    );
  }

  void selectImageVariant(ModelVariant variant) =>
      updateSettings(state.settings.copyWith(imageVariant: variant.id));

  void loadModel() {
    final model = state.activeModel;
    if (model == null || state.isBusy) return;
    final isSent = engineRepository.send({
      'type': 'load',
      'model': model.model,
      'variant': model.id,
      'context': state.contextFor(model.model),
      'turbo': state.settings.isTurbo,
    });
    if (isSent) {
      emit(state.copyWith(engine: state.engine.copyWith(isLoading: true)));
    }
  }

  void unloadModel() {
    if (!state.isBusy) engineRepository.send({'type': 'unload'});
  }

  void sendIdleTime() => engineRepository.send({
    'type': 'config',
    'idle_unload_secs': state.settings.idleMinutes * 60,
  });

  void setIdleMinutes(int minutes) {
    updateSettings(state.settings.copyWith(idleMinutes: minutes));
    sendIdleTime();
  }

  Future<void> startEngine() => engineRepository.start(
    modelsDir: state.settings.modelsDir ?? modelRepository.defaultDir,
    isMaxSpeed: state.settings.isMaxSpeed,
  );

  /// The engine reads this when it starts, so it is restarted.
  Future<void> setMaxSpeed(bool isMaxSpeed) async {
    if (state.isBusy) return showMessage(AppTexts.busy, type: .warning);
    updateSettings(state.settings.copyWith(isMaxSpeed: isMaxSpeed));
    await guard(startEngine);
  }

  Future<void> openModels() async {
    final downloads = await modelRepository.open(
      state.settings.modelsDir ?? modelRepository.defaultDir,
    );
    emit(
      state.copyWith(downloads: {for (final d in downloads) d.variant.key: d}),
    );
  }

  Future<void> chooseModelsDir() async {
    final isDownloading = state.downloads.values.any(
      (download) => download.status.isRunning,
    );
    if (isDownloading || state.isBusy) {
      return showMessage(AppTexts.modelsDirBusy, type: .warning);
    }
    await guard(() async {
      final dir = await systemRepository.pickFolder(
        initial: state.settings.modelsDir ?? modelRepository.defaultDir,
      );
      if (dir == null) return;
      updateSettings(state.settings.copyWith(modelsDir: dir));
      await openModels();
      await startEngine();
    });
  }

  void updateDownload(DownloadState download) {
    final key = download.variant.key;
    emit(state.copyWith(downloads: {...state.downloads, key: download}));
    // Lets the engine look for new models.
    if (download.isDone) engineRepository.send({'type': 'hello'});
  }

  /// Downloads [variant] and the parts every version of its model needs.
  Future<void> downloadModel(ModelVariant variant) async {
    if (state.activeVariant(variant.model) == null && !variant.isCompanion) {
      updateSettings(
        state.settings.copyWith(
          variants: {...state.settings.variants, variant.model: variant.id},
        ),
      );
    }
    final parts = [
      variant,
      for (final other in modelCatalog)
        if (other.model == variant.model &&
            !variant.isCompanion &&
            other.isCompanion)
          other,
    ];
    await guard(() async {
      for (final part in parts) {
        await modelRepository.download(part);
      }
    });
  }

  /// Downloads everything the image model needs.
  Future<void> downloadImageModel(ModelVariant variant) async {
    selectImageVariant(variant);
    await guard(() async {
      for (final part in modelCatalog) {
        final isShared = !imageVariantVram.containsKey(part.id);
        if (part.model == imageModelId && (isShared || part.id == variant.id)) {
          await modelRepository.download(part);
        }
      }
    });
  }

  Future<void> pauseDownload(ModelVariant variant) =>
      guard(() => modelRepository.pause(variant));

  Future<void> removeModel(ModelVariant variant) async {
    if (state.isBusy) return showMessage(AppTexts.busy, type: .warning);
    await guard(() async {
      // The engine keeps the files open until the model is unloaded.
      if (state.engine.isRunning) {
        engineRepository.send({'type': 'unload'});
        await Future<void>.delayed(const Duration(milliseconds: 1500));
      }
      await modelRepository.remove(variant);
    });
  }
}
