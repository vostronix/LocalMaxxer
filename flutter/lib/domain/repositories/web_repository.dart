import 'package:local_maxxer/barrel.dart';

/// Web lookups for the AI.
abstract class WebRepository {
  /// Runs the engine's tool [name] (`browser`, `web_search` or `web_fetch`).
  Future<ToolOutput> run(String name, Map<String, Object?> args);
}
