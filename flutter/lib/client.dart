import 'package:local_maxxer/barrel.dart';

void run({required DesignLanguage designLanguage}) {
  final paths = AppPaths();
  runApp(
    createApp(
      designLanguage: designLanguage,
      createCubit: (state, restoredNavigation) => LocalMaxxerAppCubit(
        state,
        engineRepository: ProcessEngineRepository(paths),
        modelRepository: HelperModelRepository(paths),
        storageRepository: FileStorageRepository(paths),
        skillRepository: FileSkillRepository(paths),
        systemRepository: DesktopSystemRepository(paths),
        webRepository: HttpWebRepository(),
        restoredNavigation: restoredNavigation,
      ),
    ),
  );
}

/// The whole app with the cubit of [createCubit], so tests can use fakes.
Widget createApp({
  required DesignLanguage designLanguage,
  required AppCubitFactory<LocalMaxxerAppCubit, LocalMaxxerAppState>
  createCubit,
}) =>
    PresentedApp<
      LocalMaxxerAppCubit,
      LocalMaxxerAppState,
      LocalMaxxerAppView,
      LocalMaxxerAppViewModel
    >(
      initialState: LocalMaxxerAppState(designLanguage: designLanguage),
      createCubit: createCubit,
      createRoutes: LocalMaxxerAppRoutes.new,
      createBuilder: LocalMaxxerBuilder.new,
      createView: (designLanguage) => createLocalMaxxerAppView,
      createViewModel: LocalMaxxerAppViewModel.new,
    );
