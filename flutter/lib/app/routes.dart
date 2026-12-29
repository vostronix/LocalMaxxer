import 'package:local_maxxer/barrel.dart';

/// ```text
/// /                launch screen
/// ├─ /welcome      WelcomeCubit
/// └─ shell with the sidebar (ShellCubit)
///    ├─ /chat      ChatCubit
///    ├─ /images    ImagesCubit
///    ├─ /jobs      JobsCubit
///    │  └─ :jobId  JobCubit
///    ├─ /models    LibraryCubit
///    └─ /settings  SettingsCubit
/// ```
final class LocalMaxxerAppRoutes
    extends AppRoutes<LocalMaxxerAppCubit, LocalMaxxerRouteSettings> {
  LocalMaxxerAppRoutes(super.app);

  @override
  String get initialLocation => '/chat';

  @override
  Widget buildLaunchScreen(BuildContext context, GoRouterState state) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  @override
  List<RouteBase> get routes => [
    buildRoute<WelcomeCubit, WelcomeView, WelcomeViewModel, WelcomeState>(
      settings: .welcome,
      path: '/welcome',
      builder: WelcomeBuilder(app.state.designLanguage),
      createView: WelcomeView.new,
      createViewModel: WelcomeViewModel.new,
      createCubit: (context, state) => WelcomeCubit(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => Shell(navigationShell: shell),
      branches: [
        for (final route in [
          _chatRoute,
          _imagesRoute,
          _jobsRoute,
          _libraryRoute,
          _settingsRoute,
        ])
          StatefulShellBranch(routes: [route]),
      ],
    ),
  ];

  RouteBase get _chatRoute =>
      buildRoute<ChatCubit, ChatView, ChatViewModel, ChatState>(
        settings: .chat,
        path: '/chat',
        builder: ChatBuilder(app.state.designLanguage),
        createView: ChatView.new,
        createViewModel: ChatViewModel.new,
        createCubit: (context, state) => ChatCubit(),
      );

  RouteBase get _imagesRoute =>
      buildRoute<ImagesCubit, ImagesView, ImagesViewModel, ImagesState>(
        settings: .images,
        path: '/images',
        createView: ImagesView.new,
        createViewModel: ImagesViewModel.new,
        createCubit: (context, state) => ImagesCubit(),
      );

  RouteBase get _jobsRoute =>
      buildRoute<JobsCubit, JobsView, JobsViewModel, JobsState>(
        settings: .jobs,
        path: '/jobs',
        createView: JobsView.new,
        createViewModel: JobsViewModel.new,
        createCubit: (context, state) => JobsCubit(),
        routes: [
          buildRoute<JobCubit, JobView, JobViewModel, JobState>(
            settings: .job,
            path: ':jobId',
            createView: JobView.new,
            createViewModel: JobViewModel.new,
            createCubit: (context, state) {
              final id = state.pathParameters['jobId']!;
              return JobCubit(
                JobState(
                  job:
                      app.state.jobById(id) ??
                      Job(id: id, createdAt: DateTime.now()),
                ),
              );
            },
          ),
        ],
      );

  RouteBase get _libraryRoute =>
      buildRoute<LibraryCubit, LibraryView, LibraryViewModel, LibraryState>(
        settings: .library,
        path: '/models',
        createView: LibraryView.new,
        createViewModel: LibraryViewModel.new,
        createCubit: (context, state) => LibraryCubit(),
      );

  RouteBase get _settingsRoute =>
      buildRoute<SettingsCubit, SettingsView, SettingsViewModel, SettingsState>(
        settings: .settings,
        path: '/settings',
        createView: SettingsView.new,
        createViewModel: SettingsViewModel.new,
        createCubit: (context, state) => SettingsCubit(),
      );
}
