/// A picture made by the image model.
final class GeneratedImage {
  const GeneratedImage({
    required this.id,
    required this.path,
    required this.prompt,
    required this.width,
    required this.height,
    required this.seed,
    required this.milliseconds,
    required this.createdAt,
  });

  factory GeneratedImage.fromJson(Map<String, Object?> json) => GeneratedImage(
    id: json['id']! as String,
    path: json['path']! as String,
    prompt: json['prompt'] as String? ?? '',
    width: (json['width'] as num?)?.toInt() ?? 0,
    height: (json['height'] as num?)?.toInt() ?? 0,
    seed: (json['seed'] as num?)?.toInt() ?? 0,
    milliseconds: (json['milliseconds'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (json['createdAt'] as num?)?.toInt() ?? 0,
    ),
  );

  final String id;
  final String path;
  final String prompt;
  final int width;
  final int height;
  final int seed;
  final int milliseconds;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'path': path,
    'prompt': prompt,
    'width': width,
    'height': height,
    'seed': seed,
    'milliseconds': milliseconds,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };
}

enum ImageSize {
  square(1024, 1024),
  wide(1344, 768),
  tall(768, 1344),
  quick(768, 768);

  const ImageSize(this.width, this.height);

  final int width;
  final int height;
}

/// The image that is being made right now.
final class ImageRun {
  const ImageRun({
    required this.id,
    required this.prompt,
    required this.size,
    this.stage = '',
    this.stageProgress = 0,
    this.jobId,
  });

  final String id;
  final String prompt;
  final ImageSize size;
  final String stage;
  final double stageProgress;
  final String? jobId;

  /// Progress over all stages, weighted by how long they take.
  double get progress {
    final (from, to) = switch (stage) {
      'text' => (0.0, 0.1),
      'load' => (0.1, 0.2),
      'denoise' => (0.2, 0.92),
      'decode' => (0.92, 1.0),
      _ => (0.0, 0.05),
    };
    return from + (to - from) * stageProgress.clamp(0, 1);
  }

  ImageRun copyWith({String? stage, double? stageProgress}) => ImageRun(
    id: id,
    prompt: prompt,
    size: size,
    stage: stage ?? this.stage,
    stageProgress: stageProgress ?? this.stageProgress,
    jobId: jobId,
  );
}
