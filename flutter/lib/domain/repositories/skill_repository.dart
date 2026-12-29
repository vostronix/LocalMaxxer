import 'package:local_maxxer/barrel.dart';

abstract class SkillRepository {
  Future<List<Skill>> loadSkills();

  /// Copies the skill file at [path] into the app.
  /// Throws a [SkillImportException] when it is not a usable skill.
  Future<Skill> importSkill(String path);

  Future<void> removeSkill(Skill skill);
}
