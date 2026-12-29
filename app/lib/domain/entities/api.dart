import 'dart:typed_data';

/// Whether other programs can reach the API server, and where.
final class ApiServerStatus {
  const ApiServerStatus({
    this.isRunning = false,
    this.error,
    this.urls = const [],
  });

  final bool isRunning;
  final String? error;

  /// The base URLs to enter in other programs.
  final List<String> urls;
}

/// A function the calling program offers the model.
final class ApiTool {
  const ApiTool({
    required this.name,
    this.description = '',
    this.parameters = const {
      'type': 'object',
      'properties': <String, Object?>{},
    },
  });

  final String name;
  final String description;

  /// A JSON schema.
  final Map<String, Object?> parameters;

  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
    'parameters': parameters,
  };
}

final class ApiToolCall {
  const ApiToolCall({required this.name, required this.args});

  final String name;
  final Map<String, Object?> args;
}

final class ApiMessage {
  const ApiMessage({
    required this.role,
    required this.text,
    this.reasoning,
    this.toolCalls = const [],
    this.pictures = const [],
  });

  /// `system`, `user`, `assistant` or `tool`.
  final String role;

  /// Has [pictureMark] where each of the [pictures] belongs.
  final String text;
  final String? reasoning;
  final List<ApiToolCall> toolCalls;

  /// Encoded image files.
  final List<Uint8List> pictures;

  static const pictureMark = '<|image_pad|>';
}

/// What another program asks the AI.
final class ApiRequest {
  const ApiRequest({
    required this.messages,
    this.model,
    this.tools = const [],
    this.effort = 'off',
    this.maxTokens,
    this.temperature,
    this.topP,
    this.topK,
  });

  /// `null` takes the model that is in use.
  final String? model;
  final List<ApiMessage> messages;
  final List<ApiTool> tools;
  final String effort;
  final int? maxTokens;
  final double? temperature;
  final double? topP;
  final int? topK;
}

/// An error the calling program gets as its answer.
final class ApiException implements Exception {
  const ApiException(this.status, this.message, {this.code, this.param});

  const ApiException.badRequest(this.message, {this.code, this.param})
    : status = 400;

  /// The HTTP status.
  final int status;
  final String message;
  final String? code;
  final String? param;

  @override
  String toString() => message;
}
