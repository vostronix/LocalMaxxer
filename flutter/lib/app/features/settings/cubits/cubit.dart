import 'package:local_maxxer/barrel.dart';

final class SettingsCubit extends PresentedCubit<SettingsState>
    with
        AncestorFinder<LocalMaxxerAppCubit, SettingsState>,
        WaitFor<SettingsWaitingObject, SettingsState, LocalMaxxerAppCubit> {
  SettingsCubit() : super(SettingsState());

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();
  AppSettings get _settings => _app.state.settings;

  void toggleTheme(bool _) => _app.toggleTheme();

  void setTools(bool isOn) =>
      _app.updateSettings(_settings.copyWith(useTools: isOn));

  void setThinkingLimit(ThinkingLimit limit) =>
      _app.updateSettings(_settings.copyWith(thinkingLimit: limit));

  void setResearchLimit(ResearchLimit limit) =>
      _app.updateSettings(_settings.copyWith(researchLimit: limit));

  void setMaxSpeed(bool isOn) => _app.setMaxSpeed(isOn);

  void setTurbo(bool isOn) =>
      _app.updateSettings(_settings.copyWith(isTurbo: isOn));

  void setIdleMinutes(int minutes) => _app.setIdleMinutes(minutes);

  Future<void> pickWorkspace() async {
    final folder = await _app.guard(_app.systemRepository.pickFolder);
    if (folder != null) {
      _app.updateSettings(_settings.copyWith(workspace: folder));
    }
  }

  Future<void> scan() => waitFor(SettingsWaitingObject.scan, _app.scanHardware);

  Future<void> importSkills() => _app.importSkills();

  Future<void> removeSkill(
    BuildContext context,
    String id, {
    required ConfirmData dialog,
  }) async {
    if (!await showConfirmDialog(context, dialog)) return;
    for (final skill in _app.state.skills) {
      if (skill.id == id) await _app.removeSkill(skill);
    }
  }
}
