import 'package:local_maxxer/barrel.dart';

/// Navigation, the chat history and the engine's status.
final class SidebarView
    extends CubitView<ShellCubit, ShellState, ShellViewModel>
    with WatchAll<ShellCubit> {
  const SidebarView({
    super.key,
    required super.createViewModel,
    required this.section,
  });

  final ShellSection section;

  void _closeDrawer(BuildContext context) =>
      Scaffold.maybeOf(context)?.closeDrawer();

  @override
  Widget buildContent(
    BuildContext context,
    ShellCubit cubit,
    ShellViewModel viewModel,
  ) {
    final spacing = context.spacing;
    final history = viewModel.history(DateTime.now());
    return Material(
      color: context.colors.sidebar,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: .all(spacing.m),
            child: Row(
              spacing: spacing.s,
              children: [
                Logo(size: context.sizes.logoS),
                Expanded(
                  child: Text(
                    viewModel.appName,
                    style: context.texts.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: viewModel.themeTooltip,
                  iconSize: context.sizes.iconM,
                  icon: Icon(
                    viewModel.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: cubit.toggleTheme,
                ),
              ],
            ),
          ),
          Padding(
            padding: .symmetric(horizontal: spacing.m),
            child: FilledButton.icon(
              icon: Icon(Icons.add, size: context.sizes.iconM),
              label: Text(viewModel.newChatLabel),
              onPressed: () {
                cubit.newChat();
                _closeDrawer(context);
              },
            ),
          ),
          Padding(
            padding: .all(spacing.s),
            child: Column(
              children: [
                for (final data in viewModel.sections)
                  ListTile(
                    dense: true,
                    leading: Icon(data.icon, size: context.sizes.iconM),
                    title: Text(data.label),
                    selected: data.section == section,
                    onTap: () {
                      cubit.openSection(data.section);
                      _closeDrawer(context);
                    },
                  ),
              ],
            ),
          ),
          const Divider(),
          if (viewModel.hasChats)
            Padding(
              padding: .fromLTRB(spacing.m, spacing.m, spacing.m, spacing.xs),
              child: TextField(
                onChanged: cubit.updateSearch,
                decoration: InputDecoration(
                  hintText: viewModel.searchHint,
                  prefixIcon: Icon(Icons.search, size: context.sizes.iconM),
                ),
              ),
            ),
          Expanded(
            child: viewModel.hasChats && history.isEmpty
                ? Center(child: Text(viewModel.noMatches))
                : ListView.builder(
                    padding: .symmetric(horizontal: spacing.s),
                    itemCount: history.length,
                    itemBuilder: (context, index) => switch (history[index]) {
                      final ChatTileData chat => _buildChat(
                        context,
                        cubit,
                        viewModel,
                        chat,
                      ),
                      final group => Padding(
                        padding: .fromLTRB(
                          spacing.s,
                          spacing.m,
                          spacing.s,
                          spacing.xs,
                        ),
                        child: Text(
                          '$group',
                          style: context.texts.labelMedium?.copyWith(
                            color: context.scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    },
                  ),
          ),
          const Divider(),
          _buildEngine(context, cubit, viewModel),
        ],
      ),
    );
  }

  Widget _buildChat(
    BuildContext context,
    ShellCubit cubit,
    ShellViewModel viewModel,
    ChatTileData chat,
  ) => ListTile(
    dense: true,
    selected: chat.isOpen && section == .chat,
    contentPadding: .only(left: context.spacing.s),
    title: Text(chat.title, maxLines: 1, overflow: .ellipsis),
    onTap: () {
      cubit.openChat(chat.id);
      _closeDrawer(context);
    },
    trailing: chat.isAnswering
        ? Padding(
            padding: .only(right: context.spacing.m),
            child: const SmallSpinner(),
          )
        : PopupMenuButton<ChatMenuAction>(
            tooltip: viewModel.chatMenuTooltip,
            iconSize: context.sizes.iconS,
            icon: const Icon(Icons.more_horiz),
            onSelected: (action) => cubit.runMenuAction(
              context,
              action,
              chat,
              renameTitle: viewModel.renameTitle,
              deleteDialog: viewModel.deleteDialog(chat),
            ),
            itemBuilder: (context) => [
              for (final action in ChatMenuAction.values)
                PopupMenuItem(
                  value: action,
                  child: Text(viewModel.menuLabel(action)),
                ),
            ],
          ),
  );

  Widget _buildEngine(
    BuildContext context,
    ShellCubit cubit,
    ShellViewModel viewModel,
  ) => Padding(
    padding: .fromLTRB(
      context.spacing.m,
      context.spacing.s,
      context.spacing.s,
      context.spacing.s,
    ),
    child: Row(
      spacing: context.spacing.s,
      children: [
        StatusDot(light: viewModel.engineLight),
        Expanded(
          child: Tooltip(
            message: viewModel.engineStatus,
            child: Text(
              viewModel.engineStatus,
              maxLines: 2,
              overflow: .ellipsis,
              style: context.texts.bodySmall,
            ),
          ),
        ),
        IconButton(
          tooltip: viewModel.toggleModelTooltip,
          iconSize: context.sizes.iconM,
          icon: Icon(
            viewModel.isModelLoaded
                ? Icons.eject_outlined
                : Icons.play_arrow_outlined,
          ),
          onPressed: viewModel.canToggleModel ? cubit.toggleModel : null,
        ),
      ],
    ),
  );
}

/// The narrow version of the sidebar.
final class RailView extends CubitView<ShellCubit, ShellState, ShellViewModel>
    with WatchAll<ShellCubit> {
  const RailView({
    super.key,
    required super.createViewModel,
    required this.section,
  });

  final ShellSection section;

  @override
  Widget buildContent(
    BuildContext context,
    ShellCubit cubit,
    ShellViewModel viewModel,
  ) => NavigationRail(
    selectedIndex: section.index,
    labelType: .all,
    leading: IconButton(
      tooltip: viewModel.menuTooltip,
      icon: const Icon(Icons.menu),
      onPressed: () => Scaffold.of(context).openDrawer(),
    ),
    destinations: [
      for (final data in viewModel.sections)
        NavigationRailDestination(
          icon: Icon(data.icon),
          label: Text(data.label),
        ),
    ],
    onDestinationSelected: (index) =>
        cubit.openSection(ShellSection.values[index]),
  );
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.light});

  final EngineLight light;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: context.sizes.statusDot,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: .circle,
        color: switch (light) {
          .off => context.scheme.error,
          .idle => context.scheme.outline,
          .working => context.colors.warning,
          .ready => context.colors.success,
        },
      ),
    ),
  );
}
