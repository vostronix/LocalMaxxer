import 'package:emberaide/barrel.dart';

/// Answers what comes in through the API server.
abstract interface class ApiHandler {
  /// The ids of the chat models that can answer.
  List<String> get apiModels;

  /// The model that answers a request for [wanted].
  /// Throws an [ApiException] when there is none.
  String pickApiModel(String? wanted);

  /// The engine's messages for [request], up to and including `done`. Fails
  /// with an [ApiException]. Cancelling the subscription stops the answer.
  Stream<EngineMessage> answerApi(ApiRequest request, {required String model});
}

/// Lets other programs use the models through the OpenAI API.
abstract class ApiRepository {
  /// Starts the server, or restarts it with other settings.
  Future<ApiServerStatus> start({
    required int port,
    required String key,
    required bool isOpenToNetwork,
    required ApiHandler handler,
  });

  Future<void> stop();

  /// A new random key.
  String createKey();
}
