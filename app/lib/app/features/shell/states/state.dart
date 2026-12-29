/// The pages of the sidebar, in the order of the shell's branches.
enum ShellSection { chat, images, jobs, library, settings }

enum ChatMenuAction { rename, delete }

final class ShellState {
  const ShellState({this.search = ''});

  final String search;
}
