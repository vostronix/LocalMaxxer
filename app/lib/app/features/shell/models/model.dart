import 'package:emberaide/barrel.dart';

@immutable
final class ChatTileData {
  const ChatTileData({
    required this.id,
    required this.title,
    required this.isOpen,
    required this.isAnswering,
  });

  final String id;
  final String title;
  final bool isOpen;
  final bool isAnswering;
}

@immutable
final class SectionTileData {
  const SectionTileData({
    required this.section,
    required this.label,
    required this.icon,
  });

  final ShellSection section;
  final String label;
  final IconData icon;
}

enum EngineLight { off, idle, working, ready }

final class ShellViewModel extends CubitViewModel<ShellCubit, ShellState> {
  ShellViewModel(super.cubit);

  EmberaideAppState get _app => cubit.app<EmberaideAppCubit>().state;

  String get appName => AppTexts.appName;
  String get newChatLabel => 'New chat';
  String get searchHint => 'Search chats';
  String get menuTooltip => 'Open sidebar';
  String get chatMenuTooltip => 'Rename or delete';
  String get noMatches => 'No chats found';
  String get renameTitle => 'Rename chat';
  bool get isDark => _app.settings.isDark;
  String get themeTooltip => isDark ? 'Light theme' : 'Dark theme';
  bool get hasChats => _app.chats.isNotEmpty;

  String menuLabel(ChatMenuAction action) => switch (action) {
    .rename => 'Rename',
    .delete => AppTexts.delete,
  };

  ConfirmData deleteDialog(ChatTileData chat) => ConfirmData(
    title: 'Delete this chat?',
    message: '"${chat.title}" is deleted for good.',
  );

  List<SectionTileData> get sections => const [
    SectionTileData(
      section: .chat,
      label: 'Chat',
      icon: Icons.chat_bubble_outline,
    ),
    SectionTileData(
      section: .images,
      label: 'Images',
      icon: Icons.image_outlined,
    ),
    SectionTileData(section: .jobs, label: 'Jobs', icon: Icons.schedule),
    SectionTileData(
      section: .library,
      label: 'Models',
      icon: Icons.download_outlined,
    ),
    SectionTileData(
      section: .settings,
      label: 'Settings',
      icon: Icons.settings_outlined,
    ),
  ];

  /// Group titles ([String]) and the chats below them ([ChatTileData]).
  List<Object> history(DateTime now) {
    final search = state.search.trim().toLowerCase();
    final chats = [
      for (final chat in _app.chats)
        if (search.isEmpty ||
            chat.title.toLowerCase().contains(search) ||
            chat.messages.any((m) => m.text.toLowerCase().contains(search)))
          chat,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final rows = <Object>[];
    String? group;
    for (final chat in chats) {
      final next = _groupOf(chat.updatedAt, now);
      if (next != group) rows.add(group = next);
      rows.add(
        ChatTileData(
          id: chat.id,
          title: chat.title,
          isOpen: chat.id == _app.openChatId,
          isAnswering: chat.id == _app.answerRun?.chatId,
        ),
      );
    }
    return rows;
  }

  static String _groupOf(DateTime time, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(time.year, time.month, time.day);
    return switch ((today.difference(day).inHours / 24).round()) {
      <= 0 => 'Today',
      1 => 'Yesterday',
      <= 7 => 'Previous 7 days',
      <= 30 => 'Previous 30 days',
      _ => 'Older',
    };
  }

  EngineLight get engineLight {
    final engine = _app.engine;
    if (!engine.isRunning) return .off;
    if (engine.isLoading || _app.isBusy) return .working;
    return engine.loadedModelId != null || engine.isImageLoaded
        ? .ready
        : .idle;
  }

  String get engineStatus {
    final engine = _app.engine;
    if (!engine.isRunning) return engine.error ?? 'Starting the engine';
    if (engine.isLoading) return 'Loading the model';
    if (_app.imageRun != null) return 'Drawing an image';
    if (_app.answerRun != null) return 'Answering';
    if (_app.isApiAnswering) return 'Answering another program';
    if (engine.loadedModelId case final id?) {
      return '${AppTexts.modelName(id)} loaded';
    }
    if (engine.isImageLoaded) return 'Image model loaded';
    return 'No model loaded';
  }

  bool get canToggleModel =>
      _app.engine.isRunning &&
      !_app.engine.isLoading &&
      !_app.isBusy &&
      _app.activeModel != null;

  bool get isModelLoaded => _app.engine.loadedModelId != null;

  String get toggleModelTooltip =>
      isModelLoaded ? 'Unload the model' : 'Load the model';
}
