import 'package:local_maxxer/barrel.dart';

final class JobsCubit extends PresentedCubit<JobsState>
    with AncestorFinder<LocalMaxxerAppCubit, JobsState> {
  JobsCubit() : super(const JobsState());

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();

  void create() => open(_app.newId('j'));

  void open(String id) => _app.goNamed(.job, pathParameters: {'jobId': id});

  void setEnabled(String id, {required bool isEnabled}) {
    final job = _app.state.jobById(id);
    if (job == null) return;
    // Counts from now, so a paused job doesn't catch up on what it missed.
    _app.saveJob(job.copyWith(isEnabled: isEnabled, createdAt: .now()));
  }

  void run(String id) {
    if (_app.state.jobById(id) case final job?) _app.runJob(job);
  }

  void stop(String id) {
    if (_app.state.jobById(id) case final job?) _app.stopJob(job);
  }
}
