import 'package:local_maxxer/barrel.dart';

final class ImagesCubit extends PresentedCubit<ImagesState>
    with AncestorFinder<LocalMaxxerAppCubit, ImagesState> {
  ImagesCubit() : super(const ImagesState());

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();

  TextEditingController get promptController => registerChangeNotifiers(
    ImagesField.prompt,
    build: TextEditingController.new,
  );

  GeneratedImage? _imageById(String? id) =>
      _app.state.images.where((image) => image.id == id).firstOrNull;

  Future<void> create() async {
    final prompt = promptController.text.trim();
    if (prompt.isEmpty) return;
    final isStarted = await _app.makeImage(
      prompt,
      size: state.size,
      base: _imageById(state.baseId),
    );
    if (!isStarted) return;
    promptController.clear();
    emit(ImagesState(size: state.size));
  }

  void stop() => _app.stopImage();

  void setSize(ImageSize size) =>
      emit(ImagesState(size: size, baseId: state.baseId));

  /// Lets the next prompt change the image [id], or `null` for a new image.
  void setBase(String? id) => emit(ImagesState(size: state.size, baseId: id));

  void open(String path) => _app.openPath(path);

  void copyPrompt(String prompt) => _app.copyText(prompt);

  void openModels() => _app.goNamed(.library);

  Future<void> delete(
    BuildContext context,
    String id, {
    required ConfirmData dialog,
  }) async {
    final image = _imageById(id);
    if (image == null || !await showConfirmDialog(context, dialog)) return;
    if (state.baseId == id) setBase(null);
    await _app.deleteImage(image);
  }
}
