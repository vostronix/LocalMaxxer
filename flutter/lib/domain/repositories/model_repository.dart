import 'package:local_maxxer/barrel.dart';

/// The model files on this computer and their downloads.
abstract class ModelRepository {
  /// Emits a state whenever a download moves on.
  Stream<DownloadState> get changes;

  String get defaultDir;

  /// Reads which models are in [modelsDir] and follows running downloads.
  Future<List<DownloadState>> open(String modelsDir);

  /// Starts or resumes the download. It goes on when the app is closed.
  Future<void> download(ModelVariant variant);

  Future<void> pause(ModelVariant variant);

  /// Deletes the files of [variant].
  Future<void> remove(ModelVariant variant);
}
