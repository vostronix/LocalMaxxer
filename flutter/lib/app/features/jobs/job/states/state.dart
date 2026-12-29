import 'package:local_maxxer/barrel.dart';

enum JobField { name, prompt, every, dayOfMonth }

final class JobState {
  const JobState({required this.job, this.showErrors = false});

  /// The job as edited, not saved yet.
  final Job job;
  final bool showErrors;

  JobState copyWith({Job? job, bool? showErrors}) =>
      JobState(job: job ?? this.job, showErrors: showErrors ?? this.showErrors);
}
