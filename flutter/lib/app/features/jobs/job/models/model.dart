import 'package:local_maxxer/barrel.dart';

@immutable
final class JobRunData {
  const JobRunData({required this.chatId, required this.title});

  final String chatId;
  final String title;
}

final class JobViewModel extends CubitViewModel<JobCubit, JobState> {
  JobViewModel(super.cubit);

  LocalMaxxerAppState get _app => cubit.app<LocalMaxxerAppCubit>().state;
  Schedule get schedule => state.job.schedule;

  String get nameLabel => 'Name';
  String get promptLabel => isImage ? 'Picture to make' : 'Task for the AI';
  String? get nameError =>
      state.showErrors && cubit.nameController.text.trim().isEmpty
      ? 'Give the job a name'
      : null;
  String? get promptError =>
      state.showErrors && cubit.promptController.text.trim().isEmpty
      ? 'Say what the AI should do'
      : null;

  bool get isImage => state.job.kind == .image;
  JobKind get kind => state.job.kind;
  String kindLabel(JobKind kind) => switch (kind) {
    .agent => 'Task',
    .image => 'Picture',
  };

  String get folderLabel => 'Folder';
  String get folder =>
      state.job.folder ?? _app.settings.workspace ?? AppTexts.defaultFolder;
  String get askLabel => 'Ask before changes and commands';
  String get askDetail => state.job.askBeforeActions
      ? 'The job waits for you when it wants to change something.'
      : 'The job changes files and runs commands without asking.';
  bool get isAsking => state.job.askBeforeActions;

  String get scheduleTitle => 'When';
  String scheduleLabel(ScheduleKind kind) => switch (kind) {
    .daily => 'Daily',
    .interval => 'Interval',
    .monthly => 'Monthly',
    .once => 'Once',
  };
  String get summary => ScheduleTexts.describe(schedule);

  String get timeLabel => AppTexts.minuteOfDay(schedule.minuteOfDay);
  String get dateLabel => switch (schedule.at) {
    final at? => AppTexts.date(at),
    null => 'Choose a date',
  };
  bool get isDateMissing =>
      state.showErrors && schedule.kind == .once && schedule.at == null;
  String get everyLabel => 'Every';
  String get dayOfMonthLabel => 'Day of the month';
  String unitLabel(IntervalUnit unit) => switch (unit) {
    .minutes => 'Minutes',
    .hours => 'Hours',
    .days => 'Days',
  };
  String weekdayLabel(int day) => ScheduleTexts.weekdays[day - 1];

  String get saveLabel => AppTexts.save;
  String get deleteLabel => AppTexts.delete;
  bool get isSaved => _app.jobById(state.job.id) != null;
  ConfirmData get deleteDialog => ConfirmData(
    title: 'Delete this job?',
    message: '"${state.job.name}" will not run again. Its chats stay.',
  );

  String get runsTitle => 'Past runs';
  List<JobRunData> get runs => [
    for (final id in _app.jobById(state.job.id)?.runIds ?? const <String>[])
      if (_app.chatById(id) case final chat?)
        JobRunData(chatId: id, title: chat.title),
  ];
}
