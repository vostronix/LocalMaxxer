import 'package:emberaide/barrel.dart';

enum SettingsWaitingObject { scan }

enum SettingsField { apiPort }

final class SettingsState extends WaitingObjectState<SettingsWaitingObject> {
  SettingsState({this.waitingObjects = const []});

  @override
  final List<SettingsWaitingObject> waitingObjects;

  @override
  SettingsState copyWith({List<SettingsWaitingObject>? waitingObjects}) =>
      SettingsState(waitingObjects: waitingObjects ?? this.waitingObjects);
}
