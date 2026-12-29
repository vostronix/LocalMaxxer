import 'package:local_maxxer/barrel.dart';

typedef LocalMaxxerAppView =
    AppView<LocalMaxxerAppCubit, LocalMaxxerAppState, LocalMaxxerAppViewModel>;

/// The Material app. It follows the theme of the settings, which
/// `AppView.material` can't do because its theme mode is fixed.
LocalMaxxerAppView createLocalMaxxerAppView({
  required ViewModelFactory<LocalMaxxerAppCubit, LocalMaxxerAppViewModel>
  createViewModel,
}) => LocalMaxxerAppView(
  createViewModel: createViewModel,
  builder: (context, cubit, viewModel) =>
      BlocSelector<LocalMaxxerAppCubit, LocalMaxxerAppState, bool>(
        bloc: cubit,
        selector: (state) => state.settings.isDark,
        builder: (context, isDark) => MaterialApp.router(
          title: viewModel.title,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: isDark ? .dark : .light,
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: cubit.scaffoldMessengerKey,
          routerConfig: cubit.router,
          builder: (context, child) =>
              ExitGuard(onExit: cubit.shutDown, child: child!),
        ),
      ),
);
