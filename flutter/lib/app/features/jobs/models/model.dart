import 'package:local_maxxer/barrel.dart';

@immutable
final class JobTileData {
  const JobTileData({
    required this.id,
    required this.name,
    required this.detail,
    required this.isEnabled,
    required this.isRunning,
  });

  final String id;
  final String name;
  final String detail;
  final bool isEnabled;
  final bool isRunning;
}

/// Texts for schedules, used by the list and by the job page.
abstract final class ScheduleTexts {
  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static String describe(Schedule schedule) {
    final time = AppTexts.minuteOfDay(schedule.minuteOfDay);
    switch (schedule.kind) {
      case .once:
        final at = schedule.at;
        return at == null
            ? 'Once'
            : 'Once on ${AppTexts.date(at)} at ${AppTexts.clock(at)}';
      case .interval:
        final unit = schedule.unit.name;
        return schedule.every == 1
            ? 'Every ${unit.substring(0, unit.length - 1)}'
            : 'Every ${schedule.every} $unit';
      case .monthly:
        return 'Every month on day ${schedule.dayOfMonth} at $time';
      case .daily:
        final days = schedule.weekdays;
        if (days.isEmpty || days.length == 7) return 'Every day at $time';
        final names = (days.toList()..sort()).map((day) => weekdays[day - 1]);
        return '${names.join(', ')} at $time';
    }
  }

  static String when(DateTime time, DateTime now) {
    final isToday =
        time.year == now.year && time.month == now.month && time.day == now.day;
    final clock = AppTexts.clock(time);
    return isToday ? 'today at $clock' : '${AppTexts.date(time)} at $clock';
  }

  static String status(JobStatus status) => switch (status) {
    .done => 'Done',
    .error => 'Failed',
    .stopped => 'Stopped',
  };
}

final class JobsViewModel extends CubitViewModel<JobsCubit, JobsState> {
  JobsViewModel(super.cubit);

  LocalMaxxerAppState get _app => cubit.app<LocalMaxxerAppCubit>().state;

  String get newLabel => 'New job';
  String get emptyTitle => 'Let the AI work on a schedule';
  String get emptyMessage =>
      'A job sends the same task again and again, for example a summary of '
      'the news each morning. Jobs run while the app is open.';
  String get hint => 'Jobs run while the app is open.';
  String get runTooltip => 'Run now';
  String get stopTooltip => 'Stop';

  List<JobTileData> get jobs {
    final now = DateTime.now();
    return [
      for (final job in _app.jobs)
        JobTileData(
          id: job.id,
          name: job.name,
          isEnabled: job.isEnabled,
          isRunning:
              _app.answerRun?.jobId == job.id || _app.imageRun?.jobId == job.id,
          detail: [
            ScheduleTexts.describe(job.schedule),
            if (job.nextRun(now) case final next?)
              'next ${ScheduleTexts.when(next, now)}',
            if ((job.lastRunAt, job.lastStatus) case (
              final time?,
              final status?,
            ))
              '${ScheduleTexts.status(status)} ${ScheduleTexts.when(time, now)}',
          ].join(' · '),
        ),
    ];
  }
}
