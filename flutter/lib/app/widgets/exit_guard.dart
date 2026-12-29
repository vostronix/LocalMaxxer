import 'dart:ui' show AppExitResponse;

import 'package:local_maxxer/barrel.dart';

/// Runs [onExit] before the window closes.
class ExitGuard extends StatefulWidget {
  const ExitGuard({super.key, required this.onExit, required this.child});

  final Future<void> Function() onExit;
  final Widget child;

  @override
  State<ExitGuard> createState() => _ExitGuardState();
}

class _ExitGuardState extends State<ExitGuard> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onExitRequested: () async {
        await widget.onExit();
        return AppExitResponse.exit;
      },
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
