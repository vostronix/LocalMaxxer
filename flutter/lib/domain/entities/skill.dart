/// Written instructions the user can turn on for a chat.
final class Skill {
  const Skill({
    required this.id,
    required this.name,
    required this.description,
    required this.text,
    required this.dir,
    required this.hasExtras,
  });

  final String id;
  final String name;
  final String description;
  final String text;
  final String dir;

  /// Scripts or references came along with it.
  final bool hasExtras;

  int get tokens => (text.length / 3.8).ceil();
}

final class SkillImportException implements Exception {
  const SkillImportException(this.message);

  final String message;

  @override
  String toString() => message;
}
