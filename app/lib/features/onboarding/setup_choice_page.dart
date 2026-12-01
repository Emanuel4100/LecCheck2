import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';
import '../settings/backup_import.dart';
import 'first_run.dart';

/// After the welcome screen (as a guest or with a new account): how the
/// courses get in. The chatbot import makes the semester itself; adding them
/// by hand starts with the semester form; a backup brings everything back,
/// and the router then moves on to Today.
class SetupChoicePage extends ConsumerStatefulWidget {
  const SetupChoicePage({super.key});

  @override
  ConsumerState<SetupChoicePage> createState() => _SetupChoicePageState();
}

class _SetupChoicePageState extends ConsumerState<SetupChoicePage> {
  @override
  void initState() {
    super.initState();
    // A first setup: Today asks about classes that already happened.
    ref.read(sharedPrefsProvider).setBool(FirstRun.newKey, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Text(l.setupChoiceTitle, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  l.setupChoiceSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                _Option(
                  icon: LecIcons.chatbot,
                  title: l.setupChoiceImport,
                  body: l.setupChoiceImportBody,
                  badge: l.setupChoiceRecommended,
                  primary: true,
                  onTap: () => context.push('/timetable-import'),
                ),
                const SizedBox(height: 12),
                _Option(
                  icon: LecIcons.edit,
                  title: l.setupChoiceManual,
                  body: l.setupChoiceManualBody,
                  onTap: () => context.push('/semester?then=courses'),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: () => importBackup(context, ref),
                    icon: const Icon(LecIcons.importData),
                    label: Text(l.importData),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One way in: a large card with what it does.
class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.badge,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? badge;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onCard = primary ? scheme.onPrimaryContainer : scheme.onSurface;
    final badge = this.badge;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: primary ? scheme.primaryContainer : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: primary
            ? BorderSide.none
            : BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primary ? scheme.primary : scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: primary
                      ? scheme.onPrimary
                      : scheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (badge != null) ...[
                      Text(
                        badge,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: onCard,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: primary
                            ? onCard.withValues(alpha: 0.8)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(LecIcons.chevronEnd, color: onCard),
            ],
          ),
        ),
      ),
    );
  }
}
