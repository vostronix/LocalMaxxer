import 'package:local_maxxer/barrel.dart';

final class LibraryView
    extends CubitView<LibraryCubit, LibraryState, LibraryViewModel>
    with WatchAll<LibraryCubit> {
  const LibraryView({super.key, required super.createViewModel});

  @override
  Widget buildContent(
    BuildContext context,
    LibraryCubit cubit,
    LibraryViewModel viewModel,
  ) => PageList(
    children: [
      for (final group in viewModel.groups)
        Section(
          title: group.title,
          description: group.description,
          children: [
            for (final data in group.downloads)
              DownloadTile(
                data: data,
                onPrimary: () => cubit.pick(data.variant),
                onPause: () => cubit.pause(data.variant),
                onDelete: () => cubit.remove(
                  context,
                  data.variant,
                  dialog: viewModel.removeDialog(data),
                ),
              ),
          ],
        ),
      Section(
        title: viewModel.folderTitle,
        description: viewModel.folderDescription,
        children: [
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(viewModel.folder),
            trailing: OutlinedButton(
              onPressed: cubit.changeFolder,
              child: Text(viewModel.changeFolderLabel),
            ),
          ),
        ],
      ),
    ],
  );
}
