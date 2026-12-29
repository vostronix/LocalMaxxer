import 'package:emberaide/barrel.dart';

final class SettingsCubit extends PresentedCubit<SettingsState>
    with
        AncestorFinder<EmberaideAppCubit, SettingsState>,
        WaitFor<SettingsWaitingObject, SettingsState, EmberaideAppCubit> {
  SettingsCubit() : super(SettingsState());

  EmberaideAppCubit get _app => app<EmberaideAppCubit>();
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

  TextEditingController get apiPortController => registerChangeNotifiers(
    SettingsField.apiPort,
    build: () => TextEditingController(text: '${_settings.apiPort}'),
  );

  void setApiOn(bool isOn) => _app.setApiOn(isOn);

  void setApiOpen(bool isOpen) => _app.setApiOpen(isOpen);

  /// Uses the port in the field, or puts the old one back if it can't be used.
  void applyApiPort() {
    final port = int.tryParse(apiPortController.text.trim());
    if (port == null || port < 1024 || port > 65535) {
      apiPortController.text = '${_settings.apiPort}';
    } else if (port != _settings.apiPort) {
      _app.setApiPort(port);
    }
  }

  void copyText(String text) => _app.copyText(text);

  void copyApiKey() {
    if (_settings.apiKey case final key?) _app.copyText(key);
  }

  Future<void> renewApiKey(
    BuildContext context, {
    required ConfirmData dialog,
  }) async {
    if (await showConfirmDialog(context, dialog)) _app.renewApiKey();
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
