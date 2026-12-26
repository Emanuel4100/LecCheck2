import 'package:material_ui/material_ui.dart';

import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';
import '../adaptive.dart';

/// The app's messages ("Marked as attended", Undo). On desktop each is a
/// small box in the window's bottom corner, at the end side, as wide as its
/// text ([_CornerMessage]); on phones Flutter's bar across the screen. Pages
/// show them with `ScaffoldMessenger.of(context).showSnackBar` as usual.
class AppMessenger extends ScaffoldMessenger {
  const AppMessenger({super.key, required super.child});

  @override
  ScaffoldMessengerState createState() => _AppMessengerState();
}

class _AppMessengerState extends ScaffoldMessengerState {
  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
    SnackBar snackBar, {
    AnimationStyle? snackBarAnimationStyle,
  }) {
    // Flutter keeps a message with a button until it's pressed. Here it goes
    // after its few seconds too, except with a screen reader.
    final persist =
        snackBar.action != null && MediaQuery.accessibleNavigationOf(context);
    return super.showSnackBar(
      AppIdiom.isDesktop
          ? _CornerMessage(
              key: snackBar.key,
              content: snackBar.content,
              action: snackBar.action,
              showCloseIcon: snackBar.showCloseIcon,
              duration: snackBar.duration,
              onVisible: snackBar.onVisible,
              persist: persist,
            )
          : SnackBar(
              key: snackBar.key,
              content: snackBar.content,
              backgroundColor: snackBar.backgroundColor,
              elevation: snackBar.elevation,
              margin: snackBar.margin,
              padding: snackBar.padding,
              width: snackBar.width,
              shape: snackBar.shape,
              hitTestBehavior: snackBar.hitTestBehavior,
              behavior: snackBar.behavior,
              action: snackBar.action,
              actionOverflowThreshold: snackBar.actionOverflowThreshold,
              showCloseIcon: snackBar.showCloseIcon,
              closeIconColor: snackBar.closeIconColor,
              duration: snackBar.duration,
              persist: persist,
              onVisible: snackBar.onVisible,
              dismissDirection: snackBar.dismissDirection,
              clipBehavior: snackBar.clipBehavior,
            ),
      snackBarAnimationStyle: snackBarAnimationStyle,
    );
  }
}

/// A [SnackBar] that draws itself: Flutter's own is always as wide as the
/// window, or a fixed width in its middle.
class _CornerMessage extends SnackBar {
  const _CornerMessage({
    super.key,
    required super.content,
    super.action,
    super.showCloseIcon,
    super.duration,
    super.onVisible,
    super.persist,
    super.animation,
  });

  @override
  SnackBar withAnimation(Animation<double> newAnimation, {Key? fallbackKey}) =>
      _CornerMessage(
        key: key ?? fallbackKey,
        content: content,
        action: action,
        showCloseIcon: showCloseIcon,
        duration: duration,
        onVisible: onVisible,
        persist: persist,
        animation: newAnimation,
      );

  @override
  State<SnackBar> createState() => _CornerMessageState();
}

class _CornerMessageState extends State<SnackBar> {
  static const _maxWidth = 480.0;
  static const _margin = 16.0;

  bool _wasVisible = false;

  @override
  void initState() {
    super.initState();
    widget.animation!.addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(SnackBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animation == oldWidget.animation) return;
    oldWidget.animation!.removeStatusListener(_onStatus);
    widget.animation!.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.animation!.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (!status.isCompleted || _wasVisible) return;
    _wasVisible = true;
    widget.onVisible?.call();
  }

  void _dismiss() =>
      ScaffoldMessenger.of(context)
          .hideCurrentSnackBar(reason: SnackBarClosedReason.dismiss);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final close = widget.showCloseIcon ?? false;
    final buttons = widget.action != null || close;
    final box = Material(
      color: colors.inverseSurface,
      elevation: 6,
      shape: theme.snackBarTheme.shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: 16, end: buttons ? 6 : 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: DefaultTextStyle(
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: colors.onInverseSurface,
                  ),
                  child: widget.content,
                ),
              ),
            ),
            if (buttons) const SizedBox(width: 8),
            ?widget.action,
            if (close)
              IconButton(
                icon: const Icon(LecIcons.close, size: 20),
                color: colors.onInverseSurface,
                tooltip: AppLocalizations.of(context).close,
                onPressed: _dismiss,
              ),
          ],
        ),
      ),
    );
    final shown = widget.animation!.drive(
      CurveTween(curve: Curves.easeOutCubic),
    );
    // Only the box takes clicks: the page beside it still works.
    return Align(
      alignment: AlignmentDirectional.bottomEnd,
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.all(_margin),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Semantics(
            container: true,
            liveRegion: true,
            onDismiss: _dismiss,
            child: FadeTransition(opacity: shown, child: box),
          ),
        ),
      ),
    );
  }
}
