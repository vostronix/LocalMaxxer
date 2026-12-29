import 'package:local_maxxer/barrel.dart';

/// Asks before something that can't be undone. `true` when confirmed.
Future<bool> showConfirmDialog(BuildContext context, ConfirmData data) async {
  final isConfirmed = await Presenter.showDialog<bool>(
    context,
    settings: PresenterDialogSettings(name: 'confirm', title: data.title),
    builder: (context) => Text(data.message),
    actionsBuilder: (context) => [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text(AppTexts.cancel),
      ),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: context.scheme.error,
          foregroundColor: context.scheme.onError,
        ),
        onPressed: () => Navigator.pop(context, true),
        child: Text(data.confirmLabel),
      ),
    ],
  );
  return isConfirmed ?? false;
}

/// Asks for a line of text. `null` when cancelled.
Future<String?> showTextDialog(
  BuildContext context, {
  required String title,
  required String initialText,
}) {
  var text = initialText;
  return Presenter.showDialog<String>(
    context,
    settings: PresenterDialogSettings(name: 'text', title: title),
    builder: (context) => TextFormField(
      initialValue: initialText,
      autofocus: true,
      onChanged: (value) => text = value,
      onFieldSubmitted: (value) => Navigator.pop(context, value),
    ),
    actionsBuilder: (context) => [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(AppTexts.cancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, text),
        child: const Text(AppTexts.save),
      ),
    ],
  );
}
