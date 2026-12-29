/// One JSON message received from the engine.
final class EngineMessage {
  const EngineMessage(this.data);

  final Map<String, Object?> data;

  String get type => text('type');
  String? get id => data['id'] as String?;

  String text(String key) => data[key] is String ? data[key]! as String : '';
  String? textOrNull(String key) =>
      data[key] is String ? data[key]! as String : null;
  bool flag(String key) => data[key] == true;
  double number(String key) => (data[key] as num?)?.toDouble() ?? 0;
  double? numberOrNull(String key) => (data[key] as num?)?.toDouble();
  int integer(String key) => (data[key] as num?)?.toInt() ?? 0;

  Map<String, Object?> object(String key) =>
      (data[key] as Map?)?.cast<String, Object?>() ?? const {};
}

/// Whether the engine process runs, and why not.
final class EngineProcessStatus {
  const EngineProcessStatus({required this.isRunning, this.error});

  final bool isRunning;
  final String? error;
}

/// The engine refused a request or did not answer.
final class EngineException implements Exception {
  const EngineException(this.message);

  final String message;

  @override
  String toString() => message;
}
