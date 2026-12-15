import 'package:material_ui/material_ui.dart';

ScaffoldMessengerState? _lastMessenger;

/// Presents a floating [SnackBar] with an explicit auto-dismiss [duration] and
/// automatic clearance above the floating bottom toolbar when present.
void showAppSnackbar(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  bool showCloseButton = false,
  Duration? duration,
  bool clearFloatingToolbar = true,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  _lastMessenger = messenger;

  final hasAction = actionLabel != null && actionLabel.trim().isNotEmpty;
  final resolvedDuration = duration ?? Duration(seconds: hasAction ? 5 : 3);

  final mediaQuery = MediaQuery.maybeOf(context);
  final extraBottomInset = clearFloatingToolbar && mediaQuery != null
      ? (mediaQuery.padding.bottom - mediaQuery.viewPadding.bottom).clamp(
          0.0,
          120.0,
        )
      : 0.0;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: resolvedDuration,
      behavior: SnackBarBehavior.floating,
      showCloseIcon: showCloseButton,
      margin: extraBottomInset > 0
          ? EdgeInsets.fromLTRB(16, 0, 16, 16 + extraBottomInset)
          : null,
      action: hasAction && onAction != null
          ? SnackBarAction(label: actionLabel, onPressed: onAction)
          : null,
    ),
  );
}

/// Immediately dismisses any visible [SnackBar].
void dismissAppSnackbar({BuildContext? context, bool immediate = false}) {
  final messenger =
      (context != null ? ScaffoldMessenger.maybeOf(context) : null) ??
      _lastMessenger;
  if (messenger == null) return;
  if (immediate) {
    messenger.removeCurrentSnackBar();
  } else {
    messenger.hideCurrentSnackBar();
  }
}
