import 'package:local_maxxer/barrel.dart';

class MessageTile extends StatelessWidget {
  const MessageTile({
    super.key,
    required this.data,
    required this.cubit,
    required this.viewModel,
  });

  final MessageData data;
  final ChatCubit cubit;
  final ChatViewModel viewModel;

  @override
  Widget build(BuildContext context) =>
      data.isUser ? _buildUser(context) : _buildAnswer(context);

  TextStyle? _muted(BuildContext context) =>
      context.texts.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant);

  Widget _buildUser(BuildContext context) => Align(
    alignment: .centerRight,
    child: Column(
      crossAxisAlignment: .end,
      spacing: context.spacing.xs,
      children: [
        if (data.attachments.isNotEmpty)
          Wrap(
            alignment: .end,
            spacing: context.spacing.xs,
            runSpacing: context.spacing.xs,
            children: [
              for (final name in data.attachments)
                Chip(
                  avatar: const Icon(Icons.attach_file),
                  label: Text(name, overflow: .ellipsis),
                ),
            ],
          ),
        if (data.text.isNotEmpty)
          FractionallySizedBox(
            widthFactor: 0.8,
            alignment: .centerRight,
            child: Align(
              alignment: .centerRight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.scheme.secondaryContainer,
                  borderRadius: .circular(context.sizes.radiusM),
                ),
                child: Padding(
                  padding: .symmetric(
                    horizontal: context.spacing.l,
                    vertical: context.spacing.m,
                  ),
                  child: Text(data.text, style: context.texts.bodyMedium),
                ),
              ),
            ),
          ),
        _buildFooter(context),
      ],
    ),
  );

  Widget _buildAnswer(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: context.spacing.m,
    children: [
      Logo(size: context.sizes.logoS),
      Expanded(
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: context.spacing.s,
          children: [
            if (data.skillsLabel case final skills?)
              Text(skills, style: _muted(context)),
            if (data.thinkingLabel case final label?)
              Expandable(
                title: label,
                icon: Icons.psychology_outlined,
                detail: data.reasoning,
              ),
            for (final part in data.parts)
              if (part is StepData)
                StepTile(data: part, cubit: cubit, viewModel: viewModel)
              else
                MarkdownText(
                  '$part',
                  onOpenLink: cubit.openLink,
                  onCopy: cubit.copy,
                ),
            if (data.activity case final activity?)
              Row(
                spacing: context.spacing.s,
                children: [
                  SmallSpinner(value: data.activityProgress),
                  Text(activity, style: _muted(context)),
                ],
              ),
            if (data.error case final error?)
              Text(
                error,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.scheme.error,
                ),
              ),
            if (data.note case final note?) Text(note, style: _muted(context)),
            _buildFooter(context),
          ],
        ),
      ),
    ],
  );

  Widget _buildFooter(BuildContext context) => Wrap(
    crossAxisAlignment: .center,
    spacing: context.spacing.xs,
    children: [
      if (data.canCopy)
        ActionPill(
          label: viewModel.copyLabel,
          icon: Icons.copy_outlined,
          onPressed: () => cubit.copy(data.copyText),
        ),
      if (data.canRetry)
        ActionPill(
          label: viewModel.retryLabel,
          icon: Icons.refresh,
          onPressed: cubit.retry,
        ),
      if (data.stats case final stats?) Text(stats, style: _muted(context)),
    ],
  );
}
