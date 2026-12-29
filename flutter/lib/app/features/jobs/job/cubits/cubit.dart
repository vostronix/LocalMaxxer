import 'package:local_maxxer/barrel.dart';

final class JobCubit extends PresentedCubit<JobState>
    with AncestorFinder<JobsCubit, JobState> {
  JobCubit(super.initialState);

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();

  TextEditingController _controller(JobField field, String text) =>
      registerChangeNotifiers(
        field,
        build: () => TextEditingController(text: text),
      );

  TextEditingController get nameController =>
      _controller(.name, state.job.name);
  TextEditingController get promptController =>
      _controller(.prompt, state.job.prompt);
  TextEditingController get everyController =>
      _controller(.every, '${state.job.schedule.every}');
  TextEditingController get dayOfMonthController =>
      _controller(.dayOfMonth, '${state.job.schedule.dayOfMonth}');

  void setKind(JobKind kind) =>
      emit(state.copyWith(job: state.job.copyWith(kind: kind)));

  void setAskBeforeActions(bool isAsking) =>
      emit(state.copyWith(job: state.job.copyWith(askBeforeActions: isAsking)));

  void updateSchedule(Schedule schedule) =>
      emit(state.copyWith(job: state.job.copyWith(schedule: schedule)));

  void toggleWeekday(int day) {
    final days = {...state.job.schedule.weekdays};
    if (!days.remove(day)) days.add(day);
    updateSchedule(state.job.schedule.copyWith(weekdays: days));
  }

  Future<void> pickFolder() async {
    final folder = await _app.guard(_app.systemRepository.pickFolder);
    if (folder == null || isClosed) return;
    emit(state.copyWith(job: state.job.copyWith(folder: folder)));
  }

  Future<void> pickTime(BuildContext context) async {
    final schedule = state.job.schedule;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: schedule.minuteOfDay ~/ 60,
        minute: schedule.minuteOfDay % 60,
      ),
    );
    if (time == null || isClosed) return;
    final minute = time.hour * 60 + time.minute;
    updateSchedule(
      schedule.copyWith(
        minuteOfDay: minute,
        at: schedule.at == null ? null : _at(schedule.at!, minute),
      ),
    );
  }

  Future<void> pickDate(BuildContext context) async {
    final schedule = state.job.schedule;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: schedule.at ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || isClosed) return;
    updateSchedule(schedule.copyWith(at: _at(date, schedule.minuteOfDay)));
  }

  static DateTime _at(DateTime day, int minuteOfDay) => DateTime(
    day.year,
    day.month,
    day.day,
    minuteOfDay ~/ 60,
    minuteOfDay % 60,
  );

  void save() {
    final name = nameController.text.trim();
    final prompt = promptController.text.trim();
    final schedule = state.job.schedule.copyWith(
      every: (int.tryParse(everyController.text) ?? 1).clamp(1, 999),
      dayOfMonth: (int.tryParse(dayOfMonthController.text) ?? 1).clamp(1, 31),
    );
    final hasNoDate = schedule.kind == .once && schedule.at == null;
    if (name.isEmpty || prompt.isEmpty || hasNoDate) {
      return emit(state.copyWith(showErrors: true));
    }
    final isNew = _app.state.jobById(state.job.id) == null;
    _app.saveJob(
      state.job.copyWith(
        name: name,
        prompt: prompt,
        schedule: schedule,
        isEnabled: isNew ? true : null,
        // The schedule starts to count when it is saved.
        createdAt: .now(),
      ),
    );
    _app.goNamed(.jobs);
  }

  Future<void> delete(
    BuildContext context, {
    required ConfirmData dialog,
  }) async {
    if (!await showConfirmDialog(context, dialog)) return;
    await _app.deleteJob(state.job);
    _app.goNamed(.jobs);
  }

  void openRun(String chatId) {
    _app
      ..openChat(chatId)
      ..goNamed(.chat);
  }
}
