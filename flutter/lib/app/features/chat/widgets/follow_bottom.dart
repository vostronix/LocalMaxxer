import 'package:local_maxxer/barrel.dart';

/// Keeps a list at its end while it grows, until the user scrolls up.
class FollowBottom extends StatefulWidget {
  const FollowBottom({
    super.key,
    required this.controller,
    required this.itemCount,
    required this.child,
  });

  final ScrollController controller;

  /// The list jumps to its end when this grows.
  final int itemCount;
  final Widget child;

  @override
  State<FollowBottom> createState() => _FollowBottomState();
}

class _FollowBottomState extends State<FollowBottom> {
  /// Jumping reveals items whose height was only estimated, which moves the
  /// end again. This many jumps in a row are enough to get there.
  static const _maxJumps = 8;
  static const _tolerance = 48.0;

  var _isFollowing = true;

  @override
  void initState() {
    super.initState();
    _scheduleJump();
  }

  @override
  void didUpdateWidget(FollowBottom old) {
    super.didUpdateWidget(old);
    if (widget.itemCount > old.itemCount) _isFollowing = true;
    if (_isFollowing) _scheduleJump();
  }

  void _scheduleJump([int count = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isFollowing || !widget.controller.hasClients) return;
      final position = widget.controller.position;
      if (position.pixels >= position.maxScrollExtent) return;
      position.jumpTo(position.maxScrollExtent);
      if (count < _maxJumps) _scheduleJump(count + 1);
    });
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical || notification.depth != 0) return false;
    final delta = notification.scrollDelta ?? 0;
    if (delta < 0) {
      _isFollowing = false;
    } else if (metrics.extentAfter < _tolerance) {
      _isFollowing = true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: widget.child,
      );
}
