import 'dart:async';

import 'package:emberaide/barrel.dart';

/// What the parts of [EmberaideAppCubit] share.
abstract base class EmberaideAppCore
    extends AppCubit<EmberaideAppState, EmberaideRouteSettings> {
  EmberaideAppCore(
    super.initialState, {
    required this.engineRepository,
    required this.modelRepository,
    required this.storageRepository,
    required this.skillRepository,
    required this.systemRepository,
    required this.webRepository,
    required this.apiRepository,
    super.restoredNavigation,
  });

  final EngineRepository engineRepository;
  final ModelRepository modelRepository;
  final StorageRepository storageRepository;
  final SkillRepository skillRepository;
  final SystemRepository systemRepository;
  final WebRepository webRepository;
  final ApiRepository apiRepository;

  static const _saveDelay = Duration(milliseconds: 400);
  Timer? _chatSaveTimer;
  var _idCount = 0;

  @override
  Future<List<Object>> get repositories async => [
    RepositoryEntry(key: EngineRepository, value: engineRepository),
    RepositoryEntry(key: ModelRepository, value: modelRepository),
    RepositoryEntry(key: StorageRepository, value: storageRepository),
    RepositoryEntry(key: SkillRepository, value: skillRepository),
    RepositoryEntry(key: SystemRepository, value: systemRepository),
    RepositoryEntry(key: WebRepository, value: webRepository),
    RepositoryEntry(key: ApiRepository, value: apiRepository),
  ];

  String newId(String prefix) {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '$prefix$time-${_idCount++}';
  }

  /// Why the engine can't start something else now.
  String get busyText =>
      state.isApiAnswering ? AppTexts.apiBusy : AppTexts.busy;

  /// Runs [task] and shows its error, if any. `null` after an error.
  Future<T?> guard<T>(Future<T> Function() task) async {
    try {
      return await task();
    } on Exception catch (error) {
      if (!isClosed) handleError(error);
      return null;
    }
  }

  void updateSettings(AppSettings settings) {
    emit(state.copyWith(settings: settings));
    unawaited(guard(() => storageRepository.saveSettings(settings)));
  }

  /// Puts [chat] in the list, or replaces the one with its id.
  void putChat(Chat chat) {
    final exists = state.chatById(chat.id) != null;
    emit(
      state.copyWith(
        chats: exists
            ? [for (final c in state.chats) c.id == chat.id ? chat : c]
            : [chat, ...state.chats],
      ),
    );
    _chatSaveTimer ??= Timer(_saveDelay, () => unawaited(saveChats()));
  }

  /// Saves the chats now instead of after a short delay.
  Future<void> saveChats() async {
    _chatSaveTimer?.cancel();
    _chatSaveTimer = null;
    await guard(() => storageRepository.saveChats(state.chats));
  }

  @override
  Future<void> close() {
    _chatSaveTimer?.cancel();
    return super.close();
  }
}
