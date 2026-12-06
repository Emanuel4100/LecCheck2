import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/update_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../session/session_actions.dart';

/// "Updating LecCheck…" over the whole window from Restart until LecCheck
/// quits, so the window closing looks meant (Windows installs with no setup
/// window, and the new version opens a few seconds later).
class UpdateClosingCover extends ConsumerWidget {
  const UpdateClosingCover({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(updateClosingProvider)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Positioned.fill(
      child: AbsorbPointer(
        child: Material(
          color: theme.colorScheme.surface,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 24),
                  Text(
                    l.updateClosingTitle,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.updateClosingBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Once, when LecCheck opens after Restart: "Updated to 2.2.0" with What's
/// new, or that the update didn't install.
void showInstalledNotice(BuildContext context, InstalledUpdate result) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final l = AppLocalizations.of(context);
  final notes = result.notesUrl;
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        result.installed
            ? l.updatedTo(result.version)
            : l.updateNotInstalled(result.version),
      ),
      duration: const Duration(seconds: 10),
      showCloseIcon: true,
      action: result.installed && notes != null
          ? SnackBarAction(
              label: l.updateWhatsNew,
              onPressed: () => openUrl(notes),
            )
          : null,
    ),
  );
}
