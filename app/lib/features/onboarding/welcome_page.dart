import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_recovery.dart';
import '../../app/providers.dart';
import '../../app/sync_providers.dart';
import '../../app/theme/motion.dart';
import '../../app/widgets/lec_logo.dart';
import '../../core/backup/snapshot_service.dart';
import '../../core/icons/lec_icons.dart';
import '../../core/sync/sync_config.dart';
import '../../l10n/gen/app_localizations.dart';
import '../settings/account_section.dart';
import '../settings/snapshot_picker.dart';

class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  Future<void> _signIn({String? devName}) async {
    final result = await signIn(context, ref, devName: devName);
    // A new account has nothing to restore: how to add the courses.
    if (result == SignInResult.newAccount && mounted) context.push('/setup');
  }

  void _setUp() {
    ref.read(restoreProvider.notifier).reset();
    context.push('/setup');
  }

  @override
  Widget build(BuildContext context) {
    // An account with data gets semesters, and the router moves on to
    // Today. One without any (known after the first sync) sets one up.
    ref.listen(restoreProvider, (_, next) {
      if (next == RestorePhase.empty) _setUp();
    });
    final restore = ref.watch(restoreProvider);
    final signedIn = ref.watch(authProvider).value != null;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final motion = AppMotion.of(context);
    final locale = ref.watch(appearanceProvider.select((a) => a.localeCode));
    final current = locale ?? Localizations.localeOf(context).languageCode;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // In the top corner, where a language switch is looked for.
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'he', label: Text('עברית')),
                  ],
                  selected: {current == 'he' ? 'he' : 'en'},
                  onSelectionChanged: (s) =>
                      ref.read(appearanceProvider.notifier).setLocale(s.first),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(24),
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: motion.slow,
                        curve: motion.spatial,
                        builder: (context, t, child) => Transform.scale(
                          scale: 0.6 + 0.4 * t,
                          child: Opacity(opacity: t.clamp(0, 1), child: child),
                        ),
                        child: const Center(child: LecLogo(size: 112)),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        l.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l.welcomeSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 40),
                      if (restore != RestorePhase.waiting) const _Backups(),
                      // Waiting for the account's data: setting up a semester now
                      // would add an empty one to the account (issue #2).
                      if (restore == RestorePhase.waiting)
                        Column(
                          children: [
                            const LinearProgressIndicator(),
                            const SizedBox(height: 12),
                            Text(l.restoringData, textAlign: TextAlign.center),
                          ],
                        )
                      else if (restore == RestorePhase.failed) ...[
                        Text(l.restoreFailed, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () =>
                              ref.read(authProvider.notifier).retryRestore(),
                          child: Text(l.retry),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _setUp,
                          child: Text(l.setUpAnyway),
                        ),
                      ] else if (signedIn)
                        FilledButton.icon(
                          onPressed: _setUp,
                          icon: const Icon(LecIcons.add),
                          label: Text(l.startNewSemester),
                        )
                      else ...[
                        FilledButton.icon(
                          onPressed: () => context.push('/setup'),
                          icon: const Icon(LecIcons.check),
                          label: Text(l.continueAsGuest),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l.guestNote,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        OutlinedButton.icon(
                          onPressed: SyncConfig.enabled ? _signIn : null,
                          icon: const Icon(LecIcons.account),
                          label: Text(l.signInWithGoogle),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          SyncConfig.enabled ? l.syncHint : l.syncNotConfigured,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (SyncConfig.devAuth)
                          TextButton(
                            onPressed: () => _signIn(devName: 'dev'),
                            child: Text(l.devSignIn),
                          ),
                        // A backup or the chatbot import: on the next
                        // screen, "How do you want to add your courses?".
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// No semesters, but automatic backups: the database was lost (emptied or
/// deleted), which looks like a new install. Not after signing out with
/// "remove": that was asked for.
class _Backups extends ConsumerWidget {
  const _Backups();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshots = ref.watch(snapshotsProvider).value ?? const [];
    if (snapshots.isEmpty ||
        snapshots.first.reason == SnapshotReason.beforeSignOut) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final busy = ref.watch(dataRecoveryProvider);

    Future<void> restore() async {
      final messenger = ScaffoldMessenger.of(context);
      final recovery = ref.read(dataRecoveryProvider.notifier);
      final picked = await pickSnapshot(context, snapshots);
      if (picked == null) return;
      try {
        await recovery.fillFrom(picked);
        messenger.showSnackBar(SnackBar(content: Text(l.restoreDone)));
      } on Object catch (e) {
        debugPrint('Backup not restored: $e');
        messenger.showSnackBar(SnackBar(content: Text(l.importFailed)));
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Card(
        child: ListTile(
          leading: const Icon(LecIcons.restore),
          title: Text(l.welcomeBackups),
          subtitle: Text(l.welcomeRestoreBackup),
          enabled: !busy,
          onTap: restore,
        ),
      ),
    );
  }
}
