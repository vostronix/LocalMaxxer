import 'package:local_maxxer/barrel.dart';

enum SettingsWaitingObject { scan }

final class SettingsState extends WaitingObjectState<SettingsWaitingObject> {
  SettingsState({this.waitingObjects = const []});

  @override
  final List<SettingsWaitingObject> waitingObjects;

  @override
  SettingsState copyWith({List<SettingsWaitingObject>? waitingObjects}) =>
      SettingsState(waitingObjects: waitingObjects ?? this.waitingObjects);
}
