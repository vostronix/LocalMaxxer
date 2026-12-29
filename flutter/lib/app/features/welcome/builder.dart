import 'package:local_maxxer/barrel.dart';

/// The welcome steps have no app bar.
class WelcomeBuilder extends LocalMaxxerBuilder {
  WelcomeBuilder(super.designLanguage);

  @override
  Widget buildPage(
    BuildContext context, {
    required Widget content,
    PresenterSettings? settings,
  }) => Scaffold(body: SafeArea(child: content));
}
