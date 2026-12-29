import 'package:emberaide/barrel.dart';

typedef EmberaideAppView =
    AppView<EmberaideAppCubit, EmberaideAppState, EmberaideAppViewModel>;

/// The Material app. It follows the theme of the settings, which
/// `AppView.material` can't do because its theme mode is fixed.
EmberaideAppView createEmberaideAppView({
  required ViewModelFactory<EmberaideAppCubit, EmberaideAppViewModel>
  createViewModel,
}) => EmberaideAppView(
  createViewModel: createViewModel,
  builder: (context, cubit, viewModel) =>
      BlocSelector<EmberaideAppCubit, EmberaideAppState, bool>(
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
