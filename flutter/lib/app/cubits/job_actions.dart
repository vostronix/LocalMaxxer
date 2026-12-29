import 'dart:async';

import 'package:local_maxxer/barrel.dart';

/// Jobs the AI does on a schedule while the app is open.
base mixin JobActions on LocalMaxxerAppCore, ChatActions, ImageActions {
  static const _checkInterval = Duration(seconds: 15);
  static const _maxRuns = 50;
  Timer? _timer;

  void startSchedule() => _timer = Timer.periodic(
    _checkInterval,
    (_) => runDueJobs(DateTime.now()),
  );

  /// Starts the job that has been due the longest, if the engine is free.
  void runDueJobs(DateTime now) {
    if (state.isBusy || !state.engine.isRunning) return;
    Job? next;
    DateTime? nextAt;
    for (final job in state.jobs) {
      final at = job.nextRun(now);
      if (at == null || at.isAfter(now)) continue;
      if (nextAt != null && !at.isBefore(nextAt)) continue;
      if (!canRun(job)) continue;
      next = job;
      nextAt = at;
    }
    if (next != null) unawaited(runJob(next));
  }

  bool canRun(Job job) => switch (job.kind) {
    .agent => state.activeModel != null,
    .image => state.canMakeImages,
  };

  Future<void> runJob(Job job) async {
    if (state.isBusy) return showMessage(AppTexts.busy, type: .warning);
    if (!canRun(job)) {
      return showMessage(
        job.kind == .image ? AppTexts.noImageModel : AppTexts.noModel,
        type: .warning,
      );
    }
    final now = DateTime.now();
    if (job.kind == .image) {
      saveJob(job.copyWith(lastRunAt: now));
      await makeImage(job.prompt, size: .square, jobId: job.id);
      return;
    }
    final chat = createChat(
      title: AppTexts.jobRunTitle(job.name, now),
      useTools: true,
      folder: job.folder,
      jobId: job.id,
    );
    putChat(
      chat.copyWith(
        messages: [ChatMessage(role: .user, text: job.prompt, createdAt: now)],
      ),
    );
    saveJob(
      job.copyWith(
        lastRunAt: now,
        runIds: [chat.id, ...job.runIds].take(_maxRuns).toList(),
      ),
    );
    await answer(
      chat.id,
      jobId: job.id,
      askBeforeActions: job.askBeforeActions,
    );
  }

  @override
  void onJobFinished(String jobId, JobStatus status) {
    final job = state.jobById(jobId);
    if (job != null) saveJob(job.copyWith(lastStatus: status));
  }

  Future<void> stopJob(Job job) async {
    if (state.answerRun?.jobId == job.id) await stopAnswer();
    if (state.imageRun?.jobId == job.id) stopImage();
  }

  void saveJob(Job job) {
    final exists = state.jobById(job.id) != null;
    _saveJobs(
      exists
          ? [for (final other in state.jobs) other.id == job.id ? job : other]
          : [job, ...state.jobs],
    );
  }

  Future<void> deleteJob(Job job) async {
    await stopJob(job);
    _saveJobs([
      for (final other in state.jobs)
        if (other.id != job.id) other,
    ]);
  }

  void _saveJobs(List<Job> jobs) {
    emit(state.copyWith(jobs: jobs));
    unawaited(guard(() => storageRepository.saveJobs(jobs)));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
