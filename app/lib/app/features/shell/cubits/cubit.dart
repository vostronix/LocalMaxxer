import 'package:emberaide/barrel.dart';

final class ShellCubit extends PresentedCubit<ShellState>
    with AncestorFinder<EmberaideAppCubit, ShellState> {
  ShellCubit() : super(const ShellState());

  EmberaideAppCubit get _app => app<EmberaideAppCubit>();

  void updateSearch(String search) => emit(ShellState(search: search));

  void openSection(ShellSection section) => _app.goNamed(switch (section) {
    .chat => .chat,
    .images => .images,
    .jobs => .jobs,
    .library => .library,
    .settings => .settings,
  });

  void newChat() => openChat(null);

  void openChat(String? id) {
    _app
      ..openChat(id)
      ..goNamed(.chat);
  }

  Future<void> runMenuAction(
    BuildContext context,
    ChatMenuAction action,
    ChatTileData chat, {
    required String renameTitle,
    required ConfirmData deleteDialog,
  }) async {
    switch (action) {
      case .rename:
        final title = await showTextDialog(
          context,
          title: renameTitle,
          initialText: chat.title,
        );
        if (title != null) _app.renameChat(chat.id, title);
      case .delete:
        if (await showConfirmDialog(context, deleteDialog)) {
          await _app.deleteChat(chat.id);
        }
    }
  }

  void toggleTheme() => _app.toggleTheme();

  void toggleModel() => _app.state.engine.loadedModelId == null
      ? _app.loadModel()
      : _app.unloadModel();
}
