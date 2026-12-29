/// What a tool that runs in the app instead of the engine returned.
final class ToolOutput {
  const ToolOutput({required this.isOk, required this.text, this.title});

  const ToolOutput.failed(this.text, {this.title}) : isOk = false;

  final bool isOk;
  final String text;
  final String? title;
}
