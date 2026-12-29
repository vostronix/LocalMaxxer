import 'package:local_maxxer/barrel.dart';

enum WelcomeStep { intro, hardware, model }

enum WelcomeWaitingObject { scan }

final class WelcomeState extends WaitingObjectState<WelcomeWaitingObject> {
  WelcomeState({
    this.step = .intro,
    this.scanProgress = 0,
    this.waitingObjects = const [],
  });

  final WelcomeStep step;
  final double scanProgress;

  @override
  final List<WelcomeWaitingObject> waitingObjects;

  @override
  WelcomeState copyWith({
    WelcomeStep? step,
    double? scanProgress,
    List<WelcomeWaitingObject>? waitingObjects,
  }) => WelcomeState(
    step: step ?? this.step,
    scanProgress: scanProgress ?? this.scanProgress,
    waitingObjects: waitingObjects ?? this.waitingObjects,
  );
}
