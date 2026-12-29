import 'package:emberaide/barrel.dart';

void run({required DesignLanguage designLanguage}) {
  final paths = AppPaths();
  runApp(
    createApp(
      designLanguage: designLanguage,
      createCubit: (state, restoredNavigation) => EmberaideAppCubit(
        state,
        engineRepository: ProcessEngineRepository(paths),
        modelRepository: HelperModelRepository(paths),
        storageRepository: FileStorageRepository(paths),
        skillRepository: FileSkillRepository(paths),
        systemRepository: DesktopSystemRepository(paths),
        webRepository: HttpWebRepository(),
        apiRepository: HttpApiRepository(),
        restoredNavigation: restoredNavigation,
      ),
    ),
  );
}

/// The whole app with the cubit of [createCubit], so tests can use fakes.
Widget createApp({
  required DesignLanguage designLanguage,
  required AppCubitFactory<EmberaideAppCubit, EmberaideAppState> createCubit,
}) =>
    PresentedApp<
      EmberaideAppCubit,
      EmberaideAppState,
      EmberaideAppView,
      EmberaideAppViewModel
    >(
      initialState: EmberaideAppState(designLanguage: designLanguage),
      createCubit: createCubit,
      createRoutes: EmberaideAppRoutes.new,
      createBuilder: EmberaideBuilder.new,
      createView: (designLanguage) => createEmberaideAppView,
      createViewModel: EmberaideAppViewModel.new,
    );
