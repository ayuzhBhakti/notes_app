import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../services/app_update_controller.dart';

/// Runs Google Play's in-app updates around the app: the launch check before
/// the first screen is routed (held behind a forced update, otherwise at most
/// a brief blank), then a check on every return to the foreground.
///
/// Shows nothing of its own: only Play's screens ever appear.
class UpdateLifecycle extends ConsumerStatefulWidget {
  const UpdateLifecycle({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<UpdateLifecycle> createState() => _UpdateLifecycleState();
}

class _UpdateLifecycleState extends ConsumerState<UpdateLifecycle>
    with WidgetsBindingObserver {
  late final AppUpdateController _controller;
  late bool _launchCheckRunning;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(appUpdateControllerProvider);
    // Nothing to wait for where Play is not available.
    _launchCheckRunning = _controller.isSupported;
    WidgetsBinding.instance.addObserver(this);
    if (_launchCheckRunning) {
      unawaited(
        _controller.checkOnLaunch().whenComplete(() {
          if (mounted) setState(() => _launchCheckRunning = false);
        }),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _controller.appForegrounded();
        unawaited(_controller.checkOnResume());
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _controller.appBackgrounded();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_launchCheckRunning) {
      return ColoredBox(color: Theme.of(context).scaffoldBackgroundColor);
    }
    return widget.child;
  }
}
