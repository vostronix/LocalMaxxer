import 'package:local_maxxer/barrel.dart';

final class ChatCubit extends PresentedCubit<ChatState>
    with
        AncestorFinder<LocalMaxxerAppCubit, ChatState>,
        WaitFor<ChatWaitingObject, ChatState, LocalMaxxerAppCubit> {
  ChatCubit() : super(ChatState());

  LocalMaxxerAppCubit get _app => app<LocalMaxxerAppCubit>();

  TextEditingController get messageController => registerChangeNotifiers(
    ChatField.message,
    build: TextEditingController.new,
  );

  FocusNode get messageFocus =>
      registerChangeNotifiers(ChatField.messageFocus, build: FocusNode.new);

  ScrollController get scrollController =>
      registerChangeNotifiers(ChatField.scroll, build: ScrollController.new);

  /// The answer to a question of the AI.
  TextEditingController get replyController => registerChangeNotifiers(
    ChatField.reply,
    build: TextEditingController.new,
  );

  Future<void> send() async {
    final text = messageController.text;
    final attachments = state.attachments;
    if (text.trim().isEmpty && attachments.isEmpty) return;
    if (state.waitingObjects.isNotEmpty) return;
    final draft = state.draft;
    messageController.clear();
    emit(state.copyWith(attachments: const []));
    final isSent = await waitFor(
      ChatWaitingObject.send,
      () => _app.sendMessage(
        text,
        attachments: attachments,
        prepare: (chat) {
          final prepared = chat.copyWith(
            useTools: draft.useTools,
            folder: draft.folder,
            skillIds: draft.skillIds,
          );
          _app.putChat(prepared);
          return prepared;
        },
      ),
    );
    if (isSent ?? false) return emit(state.copyWith(draft: const ChatDraft()));
    messageController.text = text;
    emit(state.copyWith(attachments: attachments));
  }

  void useSuggestion(String text) {
    messageController.text = text;
    messageFocus.requestFocus();
  }

  void stop() => _app.stopAnswer();

  void retry() {
    if (_app.state.openChatId case final id?) _app.retry(id);
  }

  void copy(String text) => _app.copyText(text);

  void openLink(String url) => _app.openLink(url);

  Future<void> attachFiles() async {
    final files = await waitFor(ChatWaitingObject.attach, () async {
      return [
        for (final path in await _app.systemRepository.pickFiles())
          await _app.systemRepository.readAttachment(path),
      ];
    });
    if (files == null) return;
    emit(state.copyWith(attachments: [...state.attachments, ...files]));
  }

  void removeAttachment(String id) => emit(
    state.copyWith(
      attachments: [
        for (final file in state.attachments)
          if (file.id != id) file,
      ],
    ),
  );

  /// Changes the open chat, or what the next new chat starts with.
  void _change({bool? useTools, String? folder, List<String>? skillIds}) {
    if (_app.state.openChat case final chat?) {
      return _app.putChat(
        chat.copyWith(useTools: useTools, folder: folder, skillIds: skillIds),
      );
    }
    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          useTools: useTools,
          folder: folder,
          skillIds: skillIds,
        ),
      ),
    );
  }

  void setTools({required bool isOn}) => _change(useTools: isOn);

  Future<void> pickFolder() async {
    final folder = await waitFor(
      ChatWaitingObject.attach,
      _app.systemRepository.pickFolder,
    );
    if (folder != null) _change(folder: folder);
  }

  void toggleSkill(String id) {
    final ids = _app.state.openChat?.skillIds ?? state.draft.skillIds;
    _change(
      skillIds: ids.contains(id)
          ? [
              for (final other in ids)
                if (other != id) other,
            ]
          : [...ids, id],
    );
  }

  void setEffort(ThinkingEffort effort) =>
      _app.updateSettings(_app.state.settings.copyWith(effort: effort));

  void setAskBeforeActions(bool isAsking) => _app.updateSettings(
    _app.state.settings.copyWith(askBeforeActions: isAsking),
  );

  void setContext(int context) =>
      _app.updateSettings(_app.state.settings.copyWith(context: context));

  void setModel(ModelVariant variant) => _app.selectModel(variant);

  void openModels() => _app.goNamed(.library);

  void decide(ChatStep step, {required bool allow, bool always = false}) =>
      _app.decide(step, allow: allow, always: always);

  void answerQuestion(ChatStep step) {
    _app.answerQuestion(step, replyController.text);
    replyController.clear();
  }
}
