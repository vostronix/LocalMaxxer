import 'package:local_maxxer/barrel.dart';

/// File pickers, files, links and the clipboard of the operating system.
abstract class SystemRepository {
  Future<String?> pickFolder({String? initial});
  Future<List<String>> pickFiles();
  Future<List<String>> pickSkillFiles();

  Future<Attachment> readAttachment(String path);

  /// Reads an image for the vision encoder. `null` when it can't be opened.
  Future<Picture?> readPicture(Attachment attachment);

  /// The folder the AI works in: [folder], or the default one when it is
  /// `null`. It is created when it doesn't exist.
  Future<String> prepareWorkspace(String? folder);

  /// A new file path for an image of [prompt].
  Future<String> newImagePath(String prompt);

  /// Where the engine keeps what it needs to edit the image at [imagePath].
  Future<String> prepareLatentPath(String imagePath);

  Future<bool> fileExists(String path);

  Future<void> deleteFile(String path);
  Future<void> openPath(String path);
  Future<void> openLink(String url);
  Future<void> copyText(String text);
}
