import 'package:emberaide/barrel.dart';

final class EmberaideAppViewModel
    extends AppViewModel<EmberaideAppCubit, EmberaideAppState> {
  EmberaideAppViewModel(super.cubit);

  String get title => AppTexts.appName;
}
