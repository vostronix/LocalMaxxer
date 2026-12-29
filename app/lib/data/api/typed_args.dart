import 'dart:convert';

/// The model writes every tool argument as text. This gives them the types
/// that the tool's JSON [schema] asks for.
Map<String, Object?> typedArgs(
  Map<String, Object?> args,
  Map<String, Object?> schema,
) {
  final properties = schema['properties'];
  return {
    for (final MapEntry(:key, :value) in args.entries)
      key: value is String
          ? _typed(value, properties is Map ? properties[key] : null, schema)
          : value,
  };
}

Object? _typed(String value, Object? schema, Map<String, Object?> root) {
  final types = _typesOf(schema, root);
  final text = value.trim();
  if (types.contains('integer') || types.contains('number')) {
    final number = num.tryParse(text);
    if (number != null && number.isFinite) {
      // 5.0 is not valid for "integer" in every client.
      return number == number.truncate() && number.abs() < 1e15
          ? number.toInt()
          : number;
    }
  }
  if (types.contains('boolean')) {
    final flag = bool.tryParse(text, caseSensitive: false);
    if (flag != null) return flag;
  }
  if (types.contains('null') &&
      const {'null', 'none'}.contains(text.toLowerCase())) {
    return null;
  }
  final canBeJson =
      types.isEmpty || types.contains('object') || types.contains('array');
  if (canBeJson && (text.startsWith('{') || text.startsWith('['))) {
    try {
      return jsonDecode(text);
    } on FormatException {
      // It only looked like JSON.
    }
  }
  if (types.contains('array') && !types.contains('string')) {
    return text.isEmpty ? const <Object?>[] : [value];
  }
  return value;
}

Set<String> _typesOf(
  Object? schema,
  Map<String, Object?> root, [
  int depth = 0,
]) {
  if (schema is! Map || depth > 6) return const {};
  final type = schema['type'];
  final ref = schema[r'$ref'];
  return {
    if (type is String) type,
    if (type is List) ...type.whereType<String>(),
    if (schema['enum'] case final List values)
      for (final value in values)
        switch (value) {
          null => 'null',
          num() => 'number',
          bool() => 'boolean',
          _ => 'string',
        },
    if (ref is String && ref.startsWith('#/'))
      ..._typesOf(_resolve(ref, root), root, depth + 1),
    for (final key in const ['anyOf', 'oneOf', 'allOf'])
      if (schema[key] case final List options)
        for (final option in options) ..._typesOf(option, root, depth + 1),
  };
}

Object? _resolve(String ref, Map<String, Object?> root) {
  Object? at = root;
  for (final part in ref.substring(2).split('/')) {
    at = at is Map
        ? at[part.replaceAll('~1', '/').replaceAll('~0', '~')]
        : null;
  }
  return at;
}
