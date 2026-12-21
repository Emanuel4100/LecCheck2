import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/adaptive.dart';
import '../../app/update_controller.dart';
import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';
import '../session/session_actions.dart';
import 'update_dialog.dart';

/// Where every platform's newest LecCheck is offered.
const _downloadPage = 'https://emanuel4100.github.io/LecCheck2/';

/// The installed version, for the page's text.
final _versionProvider = FutureProvider<String?>((ref) async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } on Object {
    return null;
  }
});

/// Shown instead of the app when its data was written by a newer LecCheck
/// ([DatabaseCheck.newer]): an older build was installed over a newer one.
/// The data is left as it is; updating LecCheck opens it again.
class NewerDataPage extends ConsumerStatefulWidget {
  const NewerDataPage({super.key});

  @override
  ConsumerState<NewerDataPage> createState() => _NewerDataPageState();
}

class _NewerDataPageState extends ConsumerState<NewerDataPage> {
  bool _checking = false;

  /// Set when the check found no newer release.
  bool _notFound = false;

  Future<void> _update() async {
    setState(() {
      _checking = true;
      _notFound = false;
    });
    final update = await ref.read(updateProvider.notifier).check(force: true);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _notFound = update == null;
    });
    if (update != null) await showUpdateDialog(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final version = ref.watch(_versionProvider).value ?? '';
    final canUpdate = UpdateController.supported;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  LecIcons.history,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  l.newerDataTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(
                  l.newerDataBody(version),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                if (AppIdiom.isIOS) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.newerDataAltStore,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
                if (_notFound) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.newerDataNotFound,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                if (canUpdate) ...[
                  FilledButton(
                    onPressed: _checking ? null : _update,
                    child: _checking
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l.updateInstall),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: () => openUrl(_downloadPage, context: context),
                  icon: const Icon(LecIcons.openLink),
                  label: Text(l.newerDataDownloadPage),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
