import 'package:material_ui/material_ui.dart';

import '../../core/dev/linux_rendering.dart';
import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';
import 'panopto_section.dart' show ExperimentalBadge;

/// Settings → Appearance on Linux: drawing at the monitor's refresh rate
/// instead of Flutter's 60 frames a second (linux/runner/frame_pacing.cc).
/// Experimental, so off until turned on here. The runner reads the choice when
/// LecCheck starts, so a change applies at the next start. Shown only where
/// the Linux runner answers: not on other platforms, nor in tests.
class FramePacingTile extends StatefulWidget {
  const FramePacingTile({super.key});

  @override
  State<FramePacingTile> createState() => _FramePacingTileState();
}

class _FramePacingTileState extends State<FramePacingTile> {
  LinuxRendering? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = await LinuxRendering.read();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _set(bool enabled) async {
    await LinuxRendering.setEnabled(enabled);
    // From the runner, so the switch shows what was really saved.
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    if (status == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SwitchListTile.adaptive(
      key: const ValueKey('frame-pacing'),
      secondary: const Icon(LecIcons.framePacing),
      title: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [Text(l.framePacing), const ExperimentalBadge()],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(status.wayland ? l.framePacingSubtitle : l.framePacingNoWayland),
          if (status.wayland && status.restartNeeded)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l.framePacingRestart,
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            ),
        ],
      ),
      value: status.enabled,
      // On X11 there is nothing to turn on.
      onChanged: status.wayland ? _set : null,
    );
  }
}
