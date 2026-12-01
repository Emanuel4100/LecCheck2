import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/recordings_controller.dart';
import '../../app/sync_providers.dart';
import '../../app/notification_controller.dart';
import '../../core/icons/lec_icons.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/recordings/panopto_connection.dart';
import '../../core/sync/sync_config.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/first_run.dart';
import '../settings/account_section.dart';
import '../settings/notifications_section.dart';

/// On Today after a first setup: what's left to set up, each a tap away.
/// Stays until everything is done or it's closed; waits while Today asks
/// about classes that already happened.
class GetStartedCard extends ConsumerWidget {
  const GetStartedCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(sharedPrefsProvider);
    // Rebuilt when closed or Panopto is turned down (both in prefs).
    ref.watch(_changedProvider);
    final hasCourses = ref.watch(
      coursesProvider.select((c) => c.items.isNotEmpty),
    );
    if (!(prefs.getBool(FirstRun.newKey) ?? false) ||
        (prefs.getBool(FirstRun.cardKey) ?? false) ||
        !hasCourses ||
        ref.watch(pastClassesToAskProvider).isNotEmpty) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final panoptoStatus = ref.watch(panoptoProvider.select((p) => p.status));
    final signedIn = ref.watch(authProvider).value != null;
    final items = [
      (title: l.getStartedCourses, subtitle: null, done: true, onTap: null),
      if (ref.watch(panoptoRedirectProvider) != null &&
          !(prefs.getBool(FirstRun.noPanoptoKey) ?? false))
        (
          title: l.getStartedPanopto,
          subtitle: l.getStartedPanoptoSub,
          done:
              panoptoStatus == PanoptoStatus.connected ||
              panoptoStatus == PanoptoStatus.elsewhere,
          onTap: () => _panopto(context, ref),
        ),
      if (NotificationService.supported)
        (
          title: l.getStartedReminders,
          subtitle: l.getStartedRemindersSub,
          done: ref.watch(reminderSettingsProvider.select((r) => r.any)),
          onTap: () => _reminders(context),
        ),
      if (SyncConfig.enabled)
        (
          title: l.getStartedSync,
          subtitle: l.getStartedSyncSub,
          done: signedIn,
          onTap: () => signIn(context, ref),
        ),
    ];
    final done = items.where((i) => i.done).length;
    if (done == items.length) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text(
                l.getStartedTitle,
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(l.getStartedProgress(done, items.length)),
              trailing: IconButton(
                tooltip: l.close,
                icon: const Icon(LecIcons.close),
                onPressed: () {
                  prefs.setBool(FirstRun.cardKey, true);
                  ref.invalidate(_changedProvider);
                },
              ),
            ),
            for (final item in items)
              ListTile(
                leading: Icon(
                  item.done ? LecIcons.attended : LecIcons.todo,
                  color: item.done
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
                title: Text(
                  item.title,
                  style: item.done
                      ? TextStyle(color: theme.colorScheme.onSurfaceVariant)
                      : null,
                ),
                subtitle: item.done || item.subtitle == null
                    ? null
                    : Text(item.subtitle!),
                trailing: item.done ? null : const Icon(LecIcons.chevronEnd),
                onTap: item.done ? null : item.onTap,
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Panopto in plain words first: what it does, what setting it up takes.
  Future<void> _panopto(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final choice = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                LecIcons.recording,
                size: 40,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                l.panoptoIntroTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(l.panoptoIntroBody, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 8),
              Text(
                l.panoptoIntroHow,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (PanoptoFeature.experimental) ...[
                const SizedBox(height: 8),
                Text(
                  l.panoptoIntroExperimental,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.panoptoIntroSetUp),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.panoptoIntroNo),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.panoptoIntroLater),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == true) {
      context.push('/panopto-setup');
    } else if (choice == false) {
      await ref.read(sharedPrefsProvider).setBool(FirstRun.noPanoptoKey, true);
      ref.invalidate(_changedProvider);
    }
  }

  /// The reminder settings, as in Settings (with the permission they need).
  Future<void> _reminders(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                AppLocalizations.of(context).notifications,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const NotificationsSection(),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

/// Bumped when the card's prefs change, so it rebuilds.
final _changedProvider = Provider.autoDispose<Object>((ref) => Object());
