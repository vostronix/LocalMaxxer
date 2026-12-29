import 'package:local_maxxer/barrel.dart';

/// The LocalMaxxer engine: a separate process that runs the models.
abstract class EngineRepository {
  Stream<EngineMessage> get messages;
  Stream<EngineProcessStatus> get statuses;

  /// Starts the engine, or restarts it with other settings.
  Future<void> start({required String modelsDir, required bool isMaxSpeed});

  Future<void> stop();

  /// Sends [message]. `false` when the engine is not running.
  bool send(Map<String, Object?> message);

  /// Sends [message] and waits for a message of type [answer] to it.
  /// Throws an [EngineException] on an error, or after [timeout].
  Future<EngineMessage> request(
    Map<String, Object?> message, {
    required String answer,
    void Function(EngineMessage message)? onProgress,
    Duration timeout = const Duration(minutes: 2),
  });
}
