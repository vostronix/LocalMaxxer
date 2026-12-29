import 'dart:async';

import 'package:local_maxxer/barrel.dart';

/// Making pictures with the image model.
base mixin ImageActions on LocalMaxxerAppCore {
  /// How far into the drawing an edit starts, so it keeps the picture.
  static const _editStep = 5;

  /// Draws [prompt]. With [base], that picture is changed instead.
  /// `false` when it could not start.
  Future<bool> makeImage(
    String prompt, {
    required ImageSize size,
    GeneratedImage? base,
    String? jobId,
  }) async {
    final variant = state.activeImageVariant;
    final problem = !state.canMakeImages || variant == null
        ? AppTexts.noImageModel
        : !state.engine.isRunning
        ? AppTexts.engineOff
        : state.isBusy
        ? AppTexts.busy
        : null;
    if (problem != null) {
      showMessage(problem, type: .warning);
      return false;
    }
    final text = [
      if (base != null) _sentence(base.prompt),
      _sentence(prompt),
    ].join(' ');
    final id = newId('i');
    emit(
      state.copyWith(
        imageRun: () =>
            ImageRun(id: id, prompt: text, size: size, jobId: jobId),
      ),
    );
    final isStarted = await guard(() async {
      final path = await systemRepository.newImagePath(prompt);
      final baseLatent = base == null
          ? null
          : await systemRepository.prepareLatentPath(base.path);
      final canEdit =
          baseLatent != null && await systemRepository.fileExists(baseLatent);
      return engineRepository.send({
        'type': 'image',
        'id': id,
        'prompt': text,
        'width': base?.width ?? size.width,
        'height': base?.height ?? size.height,
        'seed': base?.seed ?? DateTime.now().microsecondsSinceEpoch % (1 << 31),
        'variant': variant!.id,
        'out': path,
        'latent_out': await systemRepository.prepareLatentPath(path),
        if (canEdit) ...{'init': baseLatent, 'init_step': _editStep},
      });
    });
    if (isStarted ?? false) return true;
    _finish(.error);
    return false;
  }

  static String _sentence(String text) {
    final clean = text.trim();
    return clean.isEmpty || '.!?'.contains(clean[clean.length - 1])
        ? clean
        : '$clean.';
  }

  void stopImage() {
    if (state.imageRun case final run?) {
      engineRepository.send({'type': 'image_stop', 'id': run.id});
    }
  }

  Future<void> deleteImage(GeneratedImage image) async {
    await guard(() async {
      await systemRepository.deleteFile(image.path);
      await systemRepository.deleteFile(
        await systemRepository.prepareLatentPath(image.path),
      );
      emit(
        state.copyWith(
          images: [
            for (final other in state.images)
              if (other.id != image.id) other,
          ],
        ),
      );
      await storageRepository.saveImages(state.images);
    });
  }

  /// Handles a message of the running image. `false` when it isn't one.
  bool receiveImageMessage(EngineMessage message) {
    final run = state.imageRun;
    if (run == null || message.id != run.id) return false;
    switch (message.type) {
      case 'image_progress':
        emit(
          state.copyWith(
            imageRun: () => run.copyWith(
              stage: message.text('stage'),
              stageProgress: message.number('progress'),
            ),
          ),
        );
      case 'image_done' when message.flag('cancelled'):
        _finish(.stopped);
      case 'image_done':
        final image = GeneratedImage(
          id: run.id,
          path: message.text('path'),
          prompt: run.prompt,
          width: message.integer('width'),
          height: message.integer('height'),
          seed: message.integer('seed'),
          milliseconds: message.integer('ms'),
          createdAt: DateTime.now(),
        );
        emit(state.copyWith(images: [image, ...state.images]));
        unawaited(guard(() => storageRepository.saveImages(state.images)));
        _finish(.done);
      case 'error':
        abortImage(message.text('message'));
    }
    return true;
  }

  void abortImage(String error) {
    if (state.imageRun == null) return;
    showMessage(error, type: .error);
    _finish(.error);
  }

  void _finish(JobStatus status) {
    final jobId = state.imageRun?.jobId;
    emit(state.copyWith(imageRun: () => null));
    if (jobId != null) onJobFinished(jobId, status);
  }

  void onJobFinished(String jobId, JobStatus status);
}
