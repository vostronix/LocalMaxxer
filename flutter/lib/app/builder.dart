import 'package:local_maxxer/barrel.dart';

/// The Material frame around pages, dialogs and sheets.
class LocalMaxxerBuilder extends PresenterBuilder {
  LocalMaxxerBuilder(this.designLanguage);

  final DesignLanguage designLanguage;

  Widget buildTitle(BuildContext context, PresenterSettings? settings) =>
      Text(settings?.title ?? '');

  List<Widget>? buildActions(
    BuildContext context,
    PresenterSettings? settings,
  ) => null;

  @override
  Widget buildPage(
    BuildContext context, {
    required Widget content,
    PresenterSettings? settings,
  }) => Scaffold(
    appBar: AppBar(
      title: buildTitle(context, settings),
      actions: buildActions(context, settings),
      actionsPadding: .only(right: context.spacing.l),
    ),
    body: content,
  );

  @override
  Widget buildDialog({
    required BuildContext context,
    Widget? content,
    PresenterDialogSettings? settings,
    List<Widget>? actions,
  }) => AlertDialog(
    title: buildDialogTitle(settings: settings),
    content: SizedBox(width: context.sizes.dialogWidth, child: content),
    actions: actions,
  );

  @override
  Widget? buildDialogTitle({PresenterDialogSettings? settings}) {
    final title = settings?.title;
    return title == null ? null : Text(title);
  }

  @override
  Widget buildBottomSheet({
    required BuildContext context,
    required Widget child,
    PresenterSheetSettings? settings,
  }) => SafeArea(child: child);
}
