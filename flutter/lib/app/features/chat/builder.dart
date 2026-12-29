import 'package:local_maxxer/barrel.dart';

/// Shows the chat's title and the speed of the last answer in the app bar.
class ChatBuilder extends LocalMaxxerBuilder {
  ChatBuilder(super.designLanguage);

  @override
  Widget buildTitle(BuildContext context, PresenterSettings? settings) =>
      _ChatHeader(
        select: (viewModel) => viewModel.title,
        builder: (context, title) => Text(title, overflow: .ellipsis),
      );

  @override
  List<Widget>? buildActions(
    BuildContext context,
    PresenterSettings? settings,
  ) => [
    _ChatHeader(
      select: (viewModel) => viewModel.speed ?? '',
      builder: (context, speed) => Text(
        speed,
        style: context.texts.bodySmall?.copyWith(
          color: context.scheme.onSurfaceVariant,
        ),
      ),
    ),
  ];
}

/// Rebuilds only when the selected text changes, not for every token.
class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.select, required this.builder});

  final String Function(ChatViewModel viewModel) select;
  final Widget Function(BuildContext context, String text) builder;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<LocalMaxxerAppCubit, LocalMaxxerAppState, String>(
        selector: (_) => select(ChatViewModel(context.read<ChatCubit>())),
        builder: builder,
      );
}
