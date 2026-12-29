import 'package:local_maxxer/barrel.dart';

@immutable
final class FactData {
  const FactData({required this.label, required this.value});

  final String label;
  final String value;
}

final class WelcomeViewModel
    extends CubitViewModel<WelcomeCubit, WelcomeState> {
  WelcomeViewModel(super.cubit);

  LocalMaxxerAppState get _app => cubit.app<LocalMaxxerAppCubit>().state;

  WelcomeStep get step => state.step;

  String get title => switch (step) {
    .intro => 'Welcome to LocalMaxxer',
    .hardware => isScanning ? 'Looking at your PC' : 'Your PC',
    .model => 'Choose a model',
  };

  String get message => switch (step) {
    .intro =>
      'AI that runs on your own computer. Your chats, files and pictures '
          'stay here.',
    .hardware when isScanning =>
      'Measuring how fast your memory is. This takes a few seconds.',
    .hardware when hasScan => _app.plan?.headline ?? '',
    .hardware =>
      _app.engine.isRunning
          ? 'The scan did not work. Try it again.'
          : _app.engine.error ?? AppTexts.engineOff,
    .model =>
      'The download goes on in the background, also when the app is closed. '
          'You can add other models later.',
  };

  String get lightLabel => 'Light';
  String get darkLabel => 'Dark';
  bool get isDark => _app.settings.isDark;

  bool get isScanning =>
      state.waitingObjects.contains(WelcomeWaitingObject.scan);
  bool get hasScan => _app.hardware != null;
  double? get scanProgress =>
      state.scanProgress == 0 ? null : state.scanProgress;

  String get startLabel => 'Get started';
  String get continueLabel => 'Continue';
  String get scanAgainLabel => 'Scan again';
  String get finishLabel => switch (_app.activeModel) {
    null => 'Continue without a model',
    _ => 'Start chatting',
  };

  List<FactData> get facts => HardwareFacts(_app).build();

  List<String> get warnings => [
    for (final warning in _app.plan?.warnings ?? const <PlanWarning>[])
      if (warning.isWarning) '${warning.title}. ${warning.text}',
  ];

  List<DownloadTileData> get models {
    final presenter = DownloadPresenter(_app);
    final picks = (presenter.tier ?? ModelTier.all.last).picks;
    return [
      for (final pick in picks)
        if (_app.download(pick.model, pick.variant) case final download?)
          ?presenter.build(download.variant, showModel: true),
    ];
  }
}

/// Describes the hardware, for the welcome steps and the settings.
final class HardwareFacts {
  const HardwareFacts(this._app);

  final LocalMaxxerAppState _app;

  List<FactData> build() {
    final hardware = _app.hardware;
    if (hardware == null) return const [];
    final benchmark = _app.benchmark;
    final gpu = hardware.primaryGpu;
    return [
      FactData(
        label: 'Processor',
        value: '${hardware.cpuName} · ${hardware.cpuCores} cores',
      ),
      FactData(
        label: 'Memory',
        value: [
          '${hardware.ramGb.round()} GB',
          ?hardware.ramType,
          if (benchmark != null) '${benchmark.ramGbs.round()} GB/s',
        ].join(' · '),
      ),
      FactData(
        label: 'Graphics card',
        value: gpu == null
            ? hardware.gpuError ?? 'None found. Models run on the processor.'
            : [
                gpu.name,
                '${gpu.vramGb.toStringAsFixed(1)} GB',
                if (benchmark?.vramGbs case final speed?)
                  '${speed.round()} GB/s',
              ].join(' · '),
      ),
    ];
  }
}
