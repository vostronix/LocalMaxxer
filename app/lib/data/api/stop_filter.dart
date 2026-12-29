import 'dart:math';

/// Ends a text at the first of [stops], also when it arrives in pieces.
final class StopFilter {
  StopFilter(this.stops);

  final List<String> stops;
  var _held = '';
  var _isHit = false;

  bool get isHit => _isHit;

  /// The part of the text up to now that is safe to pass on.
  String add(String text) {
    if (_isHit) return '';
    _held += text;
    final hits = [
      for (final stop in stops)
        if (_held.contains(stop)) _held.indexOf(stop),
    ];
    if (hits.isNotEmpty) {
      _isHit = true;
      return _take(hits.reduce(min));
    }
    // Keeps an end that may turn into a stop text.
    var keep = 0;
    for (final stop in stops) {
      for (var n = min(stop.length - 1, _held.length); n > keep; n--) {
        if (_held.endsWith(stop.substring(0, n))) keep = n;
      }
    }
    return _take(_held.length - keep);
  }

  /// What was held back, once the text is over.
  String finish() => _isHit ? '' : _take(_held.length);

  String _take(int length) {
    final out = _held.substring(0, length);
    _held = _held.substring(length);
    return out;
  }
}
