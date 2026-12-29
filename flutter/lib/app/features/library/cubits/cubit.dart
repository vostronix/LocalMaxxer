import 'package:local_maxxer/barrel.dart';

final class LibraryCubit extends PresentedCubit<LibraryState>
    with AncestorFinder<LocalMaxxerAppCubit, LibraryState> {
  LibraryCubit() : super(const LibraryState());

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();

  /// Downloads [variant], or uses it when it is already here.
  void pick(ModelVariant variant) {
    final isDone = _app.state.downloads[variant.key]?.isDone ?? false;
    final isImage = variant.model == imageModelId;
    if (isDone) {
      isImage ? _app.selectImageVariant(variant) : _app.selectModel(variant);
    } else if (isImage && imageVariantVram.containsKey(variant.id)) {
      _app.downloadImageModel(variant);
    } else {
      _app.downloadModel(variant);
    }
  }

  void pause(ModelVariant variant) => _app.pauseDownload(variant);

  Future<void> remove(
    BuildContext context,
    ModelVariant variant, {
    required ConfirmData dialog,
  }) async {
    if (await showConfirmDialog(context, dialog)) {
      await _app.removeModel(variant);
    }
  }

  void changeFolder() => _app.chooseModelsDir();
}
