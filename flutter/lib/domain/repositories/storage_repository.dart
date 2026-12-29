import 'package:local_maxxer/barrel.dart';

/// What the app remembers between starts.
abstract class StorageRepository {
  Future<AppSettings> loadSettings();
  Future<void> saveSettings(AppSettings settings);

  Future<List<Chat>> loadChats();
  Future<void> saveChats(List<Chat> chats);

  Future<List<Job>> loadJobs();
  Future<void> saveJobs(List<Job> jobs);

  /// Leaves out images whose file is gone.
  Future<List<GeneratedImage>> loadImages();
  Future<void> saveImages(List<GeneratedImage> images);
}
