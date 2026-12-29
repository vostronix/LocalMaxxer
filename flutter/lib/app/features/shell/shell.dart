import 'package:local_maxxer/barrel.dart';

/// Puts the sidebar next to the pages. On narrow windows a rail takes its
/// place, and the sidebar opens over the page.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ShellCubit()..parentCubit = context.read<LocalMaxxerAppCubit>(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final sidebar = SidebarView(
          section: ShellSection.values[navigationShell.currentIndex],
          createViewModel: ShellViewModel.new,
        );
        final isWide = constraints.maxWidth >= context.sizes.sidebarBreakpoint;
        return Scaffold(
          drawer: isWide
              ? null
              : Drawer(width: context.sizes.sidebarWidth, child: sidebar),
          body: Row(
            children: [
              if (isWide)
                SizedBox(width: context.sizes.sidebarWidth, child: sidebar)
              else
                RailView(
                  section: ShellSection.values[navigationShell.currentIndex],
                  createViewModel: ShellViewModel.new,
                ),
              const VerticalDivider(),
              Expanded(child: navigationShell),
            ],
          ),
        );
      },
    ),
  );
}
