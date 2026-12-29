import 'package:local_maxxer/barrel.dart';

final class WelcomeCubit extends PresentedCubit<WelcomeState>
    with
        AncestorFinder<LocalMaxxerAppCubit, WelcomeState>,
        WaitFor<WelcomeWaitingObject, WelcomeState, LocalMaxxerAppCubit> {
  WelcomeCubit() : super(WelcomeState());

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();

  Future<void> scan() async {
    emit(state.copyWith(step: .hardware, scanProgress: 0));
    await waitFor(
      WelcomeWaitingObject.scan,
      () => _app.scanHardware(
        onProgress: (progress) {
          if (!isClosed) emit(state.copyWith(scanProgress: progress));
        },
      ),
    );
  }

  void chooseModel() => emit(state.copyWith(step: .model));

  void setDark({required bool isDark}) {
    if (_app.state.settings.isDark != isDark) _app.toggleTheme();
  }

  /// Uses [variant], after downloading it when it isn't here yet.
  void pickModel(ModelVariant variant) {
    if (_app.state.downloads[variant.key]?.isDone ?? false) {
      _app.selectModel(variant);
    } else {
      _app.downloadModel(variant);
    }
  }

  void pause(ModelVariant variant) => _app.pauseDownload(variant);

  void finish() => _app.completeOnboarding();
}
