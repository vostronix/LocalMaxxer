import 'package:local_maxxer/barrel.dart';

final class LocalMaxxerAppViewModel
    extends AppViewModel<LocalMaxxerAppCubit, LocalMaxxerAppState> {
  LocalMaxxerAppViewModel(super.cubit);

  String get title => AppTexts.appName;
}
