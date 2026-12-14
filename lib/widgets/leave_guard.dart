import 'package:flutter/material.dart';
import 'modals.dart';

/// Wraps a game screen in a PopScope that asks for confirmation before
/// leaving mid-run, matching useLeaveGuard.js.
class LeaveGuard extends StatelessWidget {
  const LeaveGuard({
    super.key,
    required this.inProgress,
    required this.child,
    this.title = 'Leave this game?',
    this.message = 'Your progress in this run will be lost.',
    this.confirmLabel = 'Leave Game',
    this.cancelLabel = 'Keep Playing',
  });

  final bool inProgress;
  final Widget child;
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;

  static Future<bool> confirm(BuildContext context, {String title = 'Leave this game?', String message = 'Your progress in this run will be lost.'}) {
    return ConfirmModal.show(context, title: title, message: message, cancelLabel: 'Keep Playing', confirmLabel: 'Leave Game');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await confirm(context, title: title, message: message);
        if (leave && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: child,
    );
  }
}
