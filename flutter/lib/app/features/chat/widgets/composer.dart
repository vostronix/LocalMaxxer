import 'package:flutter/services.dart';
import 'package:local_maxxer/barrel.dart';

/// The message field with its attachments and options.
class Composer extends StatelessWidget {
  const Composer({super.key, required this.cubit, required this.viewModel});

  final ChatCubit cubit;
  final ChatViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Padding(
      padding: .fromLTRB(spacing.xl, 0, spacing.xl, spacing.l),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.sizes.contentWidth),
          child: Card(
            color: context.scheme.surfaceContainerHigh,
            child: Padding(
              padding: .all(spacing.s),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: spacing.xs,
                children: [
                  if (viewModel.attachments.isNotEmpty)
                    _buildAttachments(context),
                  _buildField(context),
                  _buildOptions(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttachments(BuildContext context) => Wrap(
    spacing: context.spacing.s,
    runSpacing: context.spacing.s,
    children: [
      for (final file in viewModel.attachments)
        InputChip(
          avatar: Icon(
            file.isProblem ? Icons.warning_amber : Icons.attach_file,
            color: file.isProblem ? context.colors.warning : null,
          ),
          label: Text('${file.name} · ${file.detail}'),
          onDeleted: () => cubit.removeAttachment(file.id),
        ),
    ],
  );

  Widget _buildField(BuildContext context) => Row(
    crossAxisAlignment: .end,
    spacing: context.spacing.xs,
    children: [
      IconButton(
        tooltip: viewModel.attachTooltip,
        icon: viewModel.isAttaching
            ? const SmallSpinner()
            : const Icon(Icons.add),
        onPressed: viewModel.isAttaching ? null : cubit.attachFiles,
      ),
      Expanded(
        // Shift+Enter still adds a line, because only Enter alone matches.
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter): cubit.send,
            const SingleActivator(LogicalKeyboardKey.numpadEnter): cubit.send,
          },
          child: TextField(
            controller: cubit.messageController,
            focusNode: cubit.messageFocus,
            autofocus: true,
            minLines: 1,
            maxLines: context.sizes.composerLines,
            keyboardType: .multiline,
            decoration: InputDecoration(
              hintText: viewModel.messageHint,
              filled: false,
              contentPadding: .symmetric(vertical: context.spacing.m),
              border: .none,
              enabledBorder: .none,
              focusedBorder: .none,
            ),
          ),
        ),
      ),
      if (viewModel.isAnswering)
        IconButton.filled(
          tooltip: viewModel.stopTooltip,
          icon: const Icon(Icons.stop),
          onPressed: cubit.stop,
        )
      else
        IconButton.filled(
          tooltip: viewModel.sendTooltip,
          icon: const Icon(Icons.arrow_upward),
          onPressed: viewModel.canSend ? cubit.send : null,
        ),
    ],
  );

  Widget _buildOptions(BuildContext context) => Wrap(
    spacing: context.spacing.xs,
    runSpacing: context.spacing.xs,
    crossAxisAlignment: .center,
    children: [
      if (viewModel.supportsTools)
        ActionPill(
          label: viewModel.toolsLabel,
          tooltip: viewModel.toolsTooltip,
          icon: Icons.build_outlined,
          isActive: viewModel.usesTools,
          onPressed: () => cubit.setTools(isOn: !viewModel.usesTools),
        ),
      if (viewModel.usesTools) ...[
        ActionPill(
          label: viewModel.folderLabel,
          tooltip: viewModel.folderTooltip,
          icon: Icons.folder_outlined,
          onPressed: cubit.pickFolder,
        ),
        ChoiceMenu(
          label: viewModel.permissionLabel,
          icon: Icons.shield_outlined,
          choices: viewModel.permissions,
          onSelected: cubit.setAskBeforeActions,
        ),
      ],
      ChoiceMenu(
        label: viewModel.effortLabel,
        icon: Icons.psychology_outlined,
        isActive: viewModel.isThinking,
        choices: viewModel.efforts,
        onSelected: cubit.setEffort,
      ),
      if (viewModel.skills.isNotEmpty)
        ChoiceMenu(
          label: viewModel.skillsLabel,
          icon: Icons.auto_awesome_outlined,
          isActive: viewModel.hasSkillsOn,
          closeOnSelect: false,
          choices: viewModel.skills,
          onSelected: cubit.toggleSkill,
        ),
      if (viewModel.hasModel) ...[
        ChoiceMenu(
          label: viewModel.modelLabel,
          icon: Icons.memory,
          choices: viewModel.models,
          onSelected: cubit.setModel,
        ),
        ChoiceMenu(
          label: viewModel.contextLabel,
          tooltip: viewModel.contextTooltip,
          icon: Icons.data_usage,
          choices: viewModel.contexts,
          onSelected: cubit.setContext,
        ),
      ],
    ],
  );
}
