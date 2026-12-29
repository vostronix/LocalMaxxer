import 'package:local_maxxer/barrel.dart';

/// Builds an answer from the engine's messages. It is mutable, because tokens
/// arrive much faster than the screen is updated.
final class AnswerBuilder {
  AnswerBuilder(this._message)
    : _text = _message.text,
      _steps = [..._message.steps];

  final ChatMessage _message;
  final _clock = Stopwatch()..start();
  final List<ChatStep> _steps;
  final _notes = <TurnNote>[];
  String _text;
  String _reasoning = '';
  Duration? _thinkingSince;
  int? _thinkingMs;
  AnswerStats? _stats;
  String? _error;
  var _isLive = true;
  var _isCancelled = false;
  var _turn = 0;

  bool get isThinking => _thinkingSince != null;

  /// Whether a tool waits for the user.
  bool get isWaiting =>
      _steps.any((step) => step.status == .asking || step.status == .question);

  ChatMessage build() => _message.copyWith(
    text: _text,
    reasoning: _reasoning,
    thinkingMs: _thinkingMs,
    stats: _stats,
    error: _error,
    isLive: _isLive,
    isCancelled: _isCancelled,
    steps: [..._steps],
    notes: [..._notes],
  );

  void add(EngineMessage message) {
    switch (message.type) {
      case 'tokens':
        _addTokens(message);
      case 'skill':
        _steps.add(
          ChatStep.tool(
            turn: _turn,
            call: 'skill:${message.text('name')}',
            kind: 'skill',
            label: message.textOrNull('label') ?? message.text('name'),
            status: .done,
          ),
        );
      case 'tool_prep':
        _endThinking();
        if (message.text('state') == 'start') {
          _steps.add(ChatStep.tool(turn: _turn));
        }
      case 'tool_call':
        _addCall(message);
      case 'tool_ask':
        _update(
          message,
          (step) =>
              step.copyWith(status: .asking, preview: message.text('preview')),
        );
      case 'tool_start':
        _update(
          message,
          (step) =>
              step.status == .question ? step : step.copyWith(status: .running),
        );
      case 'tool_question':
        _update(
          message,
          (step) => step.copyWith(
            status: .question,
            question: message.text('question'),
          ),
        );
      case 'tool_result':
        _update(
          message,
          (step) => step.copyWith(
            status: message.flag('denied')
                ? .denied
                : message.flag('ok')
                ? .done
                : .error,
            title: message.text('title'),
            detail: message.text('detail'),
            result: message.textOrNull('model'),
            added: message.integer('added'),
            removed: message.integer('removed'),
          ),
        );
      case 'tool_model':
        _update(
          message,
          (step) => step.copyWith(result: message.text('model')),
        );
      case 'turn_end':
        _endTurn(message);
    }
  }

  void _addTokens(EngineMessage message) {
    final text = message.text('text');
    if (message.flag('think')) {
      _thinkingSince ??= _clock.elapsed;
      _reasoning = message.flag('redo') ? text : _reasoning + text;
      if (message.flag('think_done')) _endThinking();
      return;
    }
    _endThinking();
    if (message.flag('redo')) _dropText();
    if (text.isEmpty) return;
    _text += text;
    if (!_message.usesTools) return;
    final last = _steps.lastOrNull;
    if (last != null && last.isText && last.turn == _turn) {
      _steps.last = ChatStep.text(turn: _turn, text: last.text! + text);
    } else {
      _steps.add(ChatStep.text(turn: _turn, text: text));
    }
  }

  void _endThinking() {
    if (_thinkingSince case final since?) {
      _thinkingMs =
          (_thinkingMs ?? 0) + (_clock.elapsed - since).inMilliseconds;
      _thinkingSince = null;
    }
  }

  /// Takes back the text of this turn. The engine sends it again.
  String _dropText() {
    if (!_message.usesTools) {
      final said = _text;
      _text = '';
      return said;
    }
    final said = [
      for (final step in _steps)
        if (step.isText && step.turn == _turn) step.text!,
    ].join();
    _steps.removeWhere((step) => step.isText && step.turn == _turn);
    if (_text.endsWith(said)) {
      _text = _text.substring(0, _text.length - said.length);
    }
    return said;
  }

  void _addCall(EngineMessage message) {
    final index = _steps.indexWhere((step) => step.status == .preparing);
    // A call without a preparing step comes after its turn has ended.
    final turn = index >= 0 ? _steps[index].turn : (_turn > 0 ? _turn - 1 : 0);
    final step = ChatStep.tool(
      turn: turn,
      call: message.text('call'),
      name: message.text('name'),
      kind: message.text('kind'),
      label: message.text('label'),
      args: message.object('args'),
      status: .pending,
    );
    if (index >= 0) {
      _steps[index] = step;
    } else {
      _steps.add(step);
    }
  }

  void _update(EngineMessage message, ChatStep Function(ChatStep step) change) {
    final call = message.text('call');
    final index = _steps.indexWhere((s) => !s.isText && s.call == call);
    if (index >= 0) _steps[index] = change(_steps[index]);
  }

  void _endTurn(EngineMessage message) {
    if (message.integer('calls') == 0 && !message.flag('calls')) {
      _steps.removeWhere((step) => step.status == .preparing);
    }
    if (message.flag('retry')) {
      final said = _dropText();
      if (message.textOrNull('note') case final note?) {
        _notes.add(TurnNote(turn: _turn, said: said.trim(), note: note));
      }
    }
    _turn++;
  }

  void finish({AnswerStats? stats, String? error, bool isCancelled = false}) {
    _endThinking();
    _stats = stats;
    _error = error;
    _isCancelled = isCancelled;
    _isLive = false;
    _steps.removeWhere((step) => step.status == .preparing);
    for (final (index, step) in _steps.indexed) {
      _steps[index] = step.ended();
    }
  }
}
