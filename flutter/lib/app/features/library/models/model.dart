import 'package:local_maxxer/barrel.dart';

@immutable
final class ModelGroupData {
  const ModelGroupData({
    required this.title,
    required this.description,
    required this.downloads,
  });

  final String title;
  final String description;
  final List<DownloadTileData> downloads;
}

final class LibraryViewModel
    extends CubitViewModel<LibraryCubit, LibraryState> {
  LibraryViewModel(super.cubit);

  LocalMaxxerAppCubit get _cubit => cubit.app<LocalMaxxerAppCubit>();
  LocalMaxxerAppState get _app => _cubit.state;

  static const _descriptions = {
    qwenModelId: 'The all-rounder. Thinks, uses tools and sees images.',
    deepSeekModelId: 'A very big model that is read from the drive.',
    lfmModelId: 'Small and fast, also on computers with little memory.',
    imageModelId: 'Makes pictures. Needs the prompt reader and the decoder.',
  };

  List<ModelGroupData> get groups {
    final presenter = DownloadPresenter(_app);
    return [
      for (final MapEntry(key: model, value: description)
          in _descriptions.entries)
        ModelGroupData(
          title: AppTexts.modelName(model),
          description: _app.plan?.modelById(model)?.blurb ?? description,
          downloads: [
            for (final variant in modelCatalog)
              if (variant.model == model) ?presenter.build(variant),
          ],
        ),
    ];
  }

  String get folderTitle => 'Model folder';
  String get folder =>
      _app.settings.modelsDir ?? _cubit.modelRepository.defaultDir;
  String get folderDescription =>
      'The desktop app that came before this one uses the same folder.';
  String get changeFolderLabel => 'Change';

  ConfirmData removeDialog(DownloadTileData data) => ConfirmData(
    title: 'Delete ${data.title}?',
    message:
        'This frees ${AppTexts.bytes(data.variant.totalBytes)}. Other '
        'LocalMaxxer apps that use the same model folder lose it too.',
  );
}
