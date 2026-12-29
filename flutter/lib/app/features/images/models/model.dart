import 'package:local_maxxer/barrel.dart';

@immutable
final class ImageTileData {
  const ImageTileData({
    required this.id,
    required this.path,
    required this.prompt,
    required this.detail,
  });

  final String id;
  final String path;
  final String prompt;
  final String detail;
}

final class ImagesViewModel extends CubitViewModel<ImagesCubit, ImagesState> {
  ImagesViewModel(super.cubit);

  LocalMaxxerAppState get _app => cubit.app<LocalMaxxerAppCubit>().state;

  bool get isReady => _app.canMakeImages;
  bool get hasImages => _app.images.isNotEmpty;
  String get emptyTitle =>
      isReady ? 'Describe a picture' : 'The image model is missing';
  String get emptyMessage => isReady
      ? 'Your pictures are made on this computer and show up here.'
      : 'Download it to make pictures on this computer.';
  String get openModelsLabel => 'Open models';

  List<ImageTileData> get images => [
    for (final image in _app.images)
      ImageTileData(
        id: image.id,
        path: image.path,
        prompt: image.prompt,
        detail:
            '${image.width} × ${image.height} · '
            '${AppTexts.duration(Duration(milliseconds: image.milliseconds))}',
      ),
  ];

  String get editTooltip => 'Change this picture';
  String get openTooltip => 'Open';
  String get copyTooltip => 'Copy the prompt';
  String get deleteTooltip => AppTexts.delete;
  ConfirmData get deleteDialog => const ConfirmData(
    title: 'Delete this picture?',
    message: 'The file is deleted from your Images folder too.',
  );

  bool get isEditing => state.baseId != null;
  String get editingLabel => 'Changing a picture';
  String get promptHint =>
      isEditing ? 'What should be different?' : 'Describe a picture';
  String get createTooltip => isEditing ? 'Change it' : 'Create';
  String get stopTooltip => 'Stop';
  bool get canCreate => isReady && !_app.isBusy;

  String get sizeLabel => _sizeName(state.size);
  List<ChoiceData<ImageSize>> get sizes => [
    for (final size in ImageSize.values)
      ChoiceData(
        value: size,
        label: _sizeName(size),
        detail: '${size.width} × ${size.height}',
        isSelected: size == state.size,
      ),
  ];

  static String _sizeName(ImageSize size) => switch (size) {
    .square => 'Square',
    .wide => 'Wide',
    .tall => 'Tall',
    .quick => 'Quick',
  };

  bool get isDrawing => _app.imageRun != null;
  double get progress => _app.imageRun?.progress ?? 0;
  String get progressLabel => switch (_app.imageRun?.stage) {
    'text' => 'Reading your prompt',
    'load' => 'Loading the image model',
    'denoise' => 'Drawing',
    'decode' => 'Finishing the picture',
    _ => 'Starting',
  };
}
