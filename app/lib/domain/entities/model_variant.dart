/// One file of a downloadable model.
final class ModelFile {
  const ModelFile({
    required this.path,
    required this.bytes,
    required this.sha256,
    this.url,
  });

  final String path;
  final int bytes;
  final String sha256;

  /// Set when the file is not in the variant's Hugging Face repository.
  final String? url;

  String get name => path.split('/').last;
}

/// One downloadable version of a model.
final class ModelVariant {
  const ModelVariant({
    required this.model,
    required this.id,
    required this.label,
    required this.note,
    required this.repo,
    required this.revision,
    required this.dir,
    required this.files,
    this.after = '',
    this.spareBytes = 0,
    this.isDrafter = false,
    this.isVision = false,
  });

  final String model;
  final String id;
  final String label;
  final String note;
  final String repo;
  final String revision;
  final String dir;
  final List<ModelFile> files;

  /// A preparation step the engine runs after the download.
  final String after;
  final int spareBytes;
  final bool isDrafter;
  final bool isVision;

  /// Comes along with every version of the model instead of being picked.
  bool get isCompanion => isDrafter || isVision;
  String get key => '$model/$id';
  int get totalBytes => files.fold(0, (sum, file) => sum + file.bytes);
}

enum DownloadStatus {
  missing,
  downloading,
  checking,
  verifying,
  preparing,
  paused,
  done,
  error;

  bool get isRunning => switch (this) {
    downloading || checking || verifying || preparing => true,
    _ => false,
  };
}

/// How far a [ModelVariant] is downloaded.
final class DownloadState {
  const DownloadState({
    required this.variant,
    this.status = DownloadStatus.missing,
    this.doneBytes = 0,
    this.bytesPerSecond = 0,
    this.error,
    this.note,
  });

  final ModelVariant variant;
  final DownloadStatus status;
  final int doneBytes;
  final double bytesPerSecond;
  final String? error;

  /// What the downloader is waiting for.
  final String? note;

  bool get isDone => status == DownloadStatus.done;
  double get progress => variant.totalBytes == 0
      ? 0
      : (doneBytes / variant.totalBytes).clamp(0, 1).toDouble();
}
