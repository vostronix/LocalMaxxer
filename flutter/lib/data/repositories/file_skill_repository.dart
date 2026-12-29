import 'dart:convert';
import 'dart:io';

import 'package:local_maxxer/barrel.dart';
import 'package:path/path.dart' as p;

/// Keeps every skill in its own folder, as `SKILL.md` and `skill.json`.
final class FileSkillRepository implements SkillRepository {
  FileSkillRepository(this._paths);

  static const _maxBytes = 256 * 1024;
  static const _maxExtraBytes = 8 * 1024 * 1024;
  static const _maxExtraFiles = 200;
  static const _extraDirs = ['scripts', 'references', 'assets'];
  static const _extensions = {'.md', '.markdown', '.mdx', '.txt'};

  final AppPaths _paths;

  @override
  Future<List<Skill>> loadSkills() async {
    final root = Directory(_paths.skillsDir);
    if (!root.existsSync()) return const [];
    return [
      await for (final dir in root.list())
        if (dir is Directory && !dir.path.endsWith('.new'))
          ?await _read(dir.path),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<Skill?> _read(String dir) async {
    try {
      final text = await File(p.join(dir, 'SKILL.md')).readAsString();
      final info = jsonDecode(
        await File(p.join(dir, 'skill.json')).readAsString(),
      ) as Map;
      return Skill(
        id: p.basename(dir),
        name: info['name'] as String,
        description: info['description'] as String,
        text: SkillText.parse(text).body.trim(),
        dir: dir,
        hasExtras: (info['extras'] as num? ?? 0) > 0,
      );
    } on Object {
      return null; // Not a skill, or a damaged one.
    }
  }

  @override
  Future<Skill> importSkill(String path) async {
    final file = File(p.absolute(path));
    if (!_extensions.contains(p.extension(path).toLowerCase())) {
      throw const SkillImportException(
        'Skills are text files. Pick a file that ends in .md',
      );
    }
    if (p.isWithin(_paths.skillsDir, file.path)) {
      throw const SkillImportException('This skill is already in your list.');
    }
    final String text;
    try {
      final size = await file.length();
      if (size > _maxBytes) {
        throw SkillImportException(
          'This file is ${size ~/ 1024} KB. A skill can be up to '
          '${_maxBytes ~/ 1024} KB.',
        );
      }
      text = await file.readAsString();
    } on FileSystemException {
      throw const SkillImportException('This is not a readable text file.');
    }
    final parsed = SkillText.parse(text);
    if (parsed.body.trim().isEmpty) {
      throw const SkillImportException(
        'This file is empty, so there is nothing for the AI to follow.',
      );
    }
    final name = parsed.nameFor(file.path);
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final id = slug.isEmpty
        ? 'skill-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}'
        : slug.substring(0, slug.length.clamp(0, 60));

    // Built next to the old version, so a failure leaves that one alone.
    final dir = Directory(p.join(_paths.skillsDir, id));
    final fresh = Directory('${dir.path}.new');
    if (fresh.existsSync()) await fresh.delete(recursive: true);
    await fresh.create(recursive: true);
    await File(p.join(fresh.path, 'SKILL.md')).writeAsString(text);
    final extras = p.basename(path).toLowerCase() == 'skill.md'
        ? await _copyExtras(file.parent.path, fresh.path)
        : 0;
    await File(p.join(fresh.path, 'skill.json')).writeAsString(
      jsonEncode({
        'name': name,
        'description': parsed.description,
        'added': DateTime.now().millisecondsSinceEpoch,
        'extras': extras,
      }),
    );
    if (dir.existsSync()) await dir.delete(recursive: true);
    await fresh.rename(dir.path);
    return (await _read(dir.path))!;
  }

  Future<int> _copyExtras(String from, String to) async {
    var count = 0;
    var bytes = 0;
    for (final name in _extraDirs) {
      final source = Directory(p.join(from, name));
      if (!source.existsSync()) continue;
      await for (final entity in source.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        bytes += await entity.length();
        if (++count > _maxExtraFiles || bytes > _maxExtraBytes) {
          throw const SkillImportException(
            'The files that come with this skill are too big.',
          );
        }
        final target = p.join(to, p.relative(entity.path, from: from));
        await Directory(p.dirname(target)).create(recursive: true);
        await entity.copy(target);
      }
    }
    return count;
  }

  @override
  Future<void> removeSkill(Skill skill) =>
      Directory(skill.dir).delete(recursive: true);
}

/// A skill file, split into its front matter and the instructions.
final class SkillText {
  const SkillText({required this.fields, required this.body});

  factory SkillText.parse(String text) {
    final clean = text.replaceFirst('\uFEFF', '');
    final match = RegExp(r'^---[ \t]*\r?\n([\s\S]*?)\r?\n---[ \t]*(?:\r?\n|$)')
        .firstMatch(clean);
    if (match == null) return SkillText(fields: const {}, body: clean);
    final fields = <String, String>{};
    String? key;
    for (final line in const LineSplitter().convert(match[1]!)) {
      final field = RegExp(r'^([A-Za-z][\w-]*):\s*(.*)$').firstMatch(line);
      if (field != null) {
        key = field[1]!.toLowerCase();
        final value = field[2]!.trim();
        fields[key] = RegExp(r'^[>|][+-]?$').hasMatch(value) ? '' : value;
      } else if (key != null && line.startsWith(RegExp(r'\s'))) {
        fields[key] = '${fields[key]} ${line.trim()}'.trim();
      }
    }
    return SkillText(
      fields: fields.map((key, value) => MapEntry(key, _unquote(value))),
      body: clean.substring(match.end),
    );
  }

  final Map<String, String> fields;
  final String body;

  static String _unquote(String value) {
    if (value.length < 2) return value;
    final quote = value[0];
    return (quote == '"' || quote == "'") && value.endsWith(quote)
        ? value.substring(1, value.length - 1).replaceAll(r'\"', '"')
        : value;
  }

  static String _shorten(String text, int length) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length <= length
        ? clean
        : '${clean.substring(0, length - 1).trimRight()}…';
  }

  String nameFor(String path) {
    final base = p.basenameWithoutExtension(path);
    final heading = RegExp(
      r'^#\s+(.+)$',
      multiLine: true,
    ).firstMatch(body)?[1]?.replaceAll(RegExp('[*_`]'), '').trim();
    final isGeneric = RegExp(
      r'^(skill|readme)$',
      caseSensitive: false,
    ).hasMatch(base);
    final name = [
      fields['name'],
      heading,
      isGeneric ? p.basename(p.dirname(path)) : base,
    ].firstWhere((name) => name != null && name.isNotEmpty)!;
    return _shorten(name, 64);
  }

  String get description {
    if (fields['description'] case final text? when text.isNotEmpty) {
      return _shorten(text, 400);
    }
    final first = body
        .split(RegExp(r'\r?\n\s*\r?\n'))
        .map((part) => part.trim())
        .firstWhere(
          (part) =>
              part.isNotEmpty &&
              !part.startsWith(RegExp(r'#|```|\||<|---|[-*] ')),
          orElse: () => '',
        );
    return _shorten(first.replaceAll(RegExp('[*_`]'), ''), 400);
  }
}
