import 'package:flutter/services.dart';
import 'package:local_maxxer/barrel.dart';

final class ImagesView
    extends CubitView<ImagesCubit, ImagesState, ImagesViewModel>
    with WatchAll<ImagesCubit> {
  const ImagesView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    ImagesCubit cubit,
    ImagesViewModel viewModel,
  ) => Column(
    children: [
      Expanded(
        child: viewModel.hasImages
            ? _buildGrid(context, cubit, viewModel)
            : EmptyState(
                icon: Icons.image_outlined,
                title: viewModel.emptyTitle,
                message: viewModel.emptyMessage,
                action: viewModel.isReady
                    ? null
                    : FilledButton(
                        onPressed: cubit.openModels,
                        child: Text(viewModel.openModelsLabel),
                      ),
              ),
      ),
      if (viewModel.isReady) _buildPrompt(context, cubit, viewModel),
    ],
  );

  Widget _buildGrid(
    BuildContext context,
    ImagesCubit cubit,
    ImagesViewModel viewModel,
  ) {
    final images = viewModel.images;
    return GridView.builder(
      padding: .all(context.spacing.xl),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: context.sizes.thumbnail,
        mainAxisSpacing: context.spacing.l,
        crossAxisSpacing: context.spacing.l,
        childAspectRatio: 0.72,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) =>
          _buildImage(context, cubit, viewModel, images[index]),
    );
  }

  Widget _buildImage(
    BuildContext context,
    ImagesCubit cubit,
    ImagesViewModel viewModel,
    ImageTileData image,
  ) => Card(
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: InkWell(
            onTap: () => cubit.open(image.path),
            child: Image(
              image: ResizeImage(
                localImage(image.path),
                width: context.sizes.thumbnail.round() * 2,
              ),
              fit: .cover,
              semanticLabel: image.prompt,
              errorBuilder: (context, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
        Padding(
          padding: .fromLTRB(
            context.spacing.m,
            context.spacing.s,
            context.spacing.m,
            0,
          ),
          child: Tooltip(
            message: image.prompt,
            child: Text(image.prompt, maxLines: 1, overflow: .ellipsis),
          ),
        ),
        Padding(
          padding: .symmetric(horizontal: context.spacing.m),
          child: Text(
            image.detail,
            style: context.texts.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ),
        Row(
          mainAxisAlignment: .spaceEvenly,
          children: [
            for (final (icon, tooltip, action) in [
              (
                Icons.brush_outlined,
                viewModel.editTooltip,
                () => cubit.setBase(image.id),
              ),
              (
                Icons.open_in_new,
                viewModel.openTooltip,
                () => cubit.open(image.path),
              ),
              (
                Icons.copy_outlined,
                viewModel.copyTooltip,
                () => cubit.copyPrompt(image.prompt),
              ),
              (
                Icons.delete_outline,
                viewModel.deleteTooltip,
                () => cubit.delete(
                  context,
                  image.id,
                  dialog: viewModel.deleteDialog,
                ),
              ),
            ])
              IconButton(
                iconSize: context.sizes.iconS,
                tooltip: tooltip,
                icon: Icon(icon),
                onPressed: action,
              ),
          ],
        ),
      ],
    ),
  );

  Widget _buildPrompt(
    BuildContext context,
    ImagesCubit cubit,
    ImagesViewModel viewModel,
  ) => Padding(
    padding: .fromLTRB(
      context.spacing.xl,
      0,
      context.spacing.xl,
      context.spacing.l,
    ),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.sizes.contentWidth),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: context.spacing.s,
          children: [
            if (viewModel.isDrawing) ...[
              Text(viewModel.progressLabel, style: context.texts.bodySmall),
              LinearProgressIndicator(value: viewModel.progress),
            ],
            if (viewModel.isEditing)
              Align(
                alignment: .centerLeft,
                child: InputChip(
                  avatar: const Icon(Icons.brush_outlined),
                  label: Text(viewModel.editingLabel),
                  onDeleted: () => cubit.setBase(null),
                ),
              ),
            Row(
              spacing: context.spacing.s,
              children: [
                if (!viewModel.isEditing)
                  ChoiceMenu(
                    label: viewModel.sizeLabel,
                    icon: Icons.aspect_ratio,
                    choices: viewModel.sizes,
                    onSelected: cubit.setSize,
                  ),
                Expanded(
                  child: CallbackShortcuts(
                    bindings: {
                      const SingleActivator(LogicalKeyboardKey.enter):
                          cubit.create,
                    },
                    child: TextField(
                      controller: cubit.promptController,
                      minLines: 1,
                      maxLines: context.sizes.composerLines,
                      decoration: InputDecoration(
                        hintText: viewModel.promptHint,
                      ),
                    ),
                  ),
                ),
                if (viewModel.isDrawing)
                  IconButton.filled(
                    tooltip: viewModel.stopTooltip,
                    icon: const Icon(Icons.stop),
                    onPressed: cubit.stop,
                  )
                else
                  IconButton.filled(
                    tooltip: viewModel.createTooltip,
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: viewModel.canCreate ? cubit.create : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
