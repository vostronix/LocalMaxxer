import 'package:local_maxxer/barrel.dart';

final class ChatView extends CubitView<ChatCubit, ChatState, ChatViewModel>
    with WatchAll<ChatCubit> {
  const ChatView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    ChatCubit cubit,
    ChatViewModel viewModel,
  ) => Column(
    children: [
      Expanded(
        child: viewModel.isEmpty
            ? _buildEmpty(context, cubit, viewModel)
            : _buildMessages(context, cubit, viewModel),
      ),
      Composer(cubit: cubit, viewModel: viewModel),
    ],
  );

  Widget _buildEmpty(
    BuildContext context,
    ChatCubit cubit,
    ChatViewModel viewModel,
  ) => EmptyState(
    title: viewModel.emptyTitle,
    message: viewModel.emptyMessage,
    action: viewModel.hasModel
        ? Wrap(
            alignment: .center,
            spacing: context.spacing.s,
            runSpacing: context.spacing.s,
            children: [
              for (final suggestion in viewModel.suggestions)
                ActionChip(
                  label: Text(suggestion),
                  onPressed: () => cubit.useSuggestion(suggestion),
                ),
            ],
          )
        : FilledButton(
            onPressed: cubit.openModels,
            child: Text(viewModel.openModelsLabel),
          ),
  );

  Widget _buildMessages(
    BuildContext context,
    ChatCubit cubit,
    ChatViewModel viewModel,
  ) => SelectionArea(
    child: FollowBottom(
      key: ValueKey(viewModel.chatId),
      controller: cubit.scrollController,
      itemCount: viewModel.messageCount,
      child: ListView.builder(
        controller: cubit.scrollController,
        padding: .all(context.spacing.xl),
        itemCount: viewModel.messageCount,
        itemBuilder: (context, index) => Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: context.sizes.contentWidth),
            child: Padding(
              padding: .only(bottom: context.spacing.xl),
              child: MessageTile(
                data: viewModel.message(index),
                cubit: cubit,
                viewModel: viewModel,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
