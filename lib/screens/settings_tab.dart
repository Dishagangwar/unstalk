import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/form_widgets.dart';
import '../state/app_state.dart';
import '../native/native_bridge.dart';
import '../widgets/accessibility_prompt.dart';
import 'login_screen.dart';
import 'reminder_screen.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool _reminders = true;

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _testSiren() async {
    final played = await NativeBridge.previewSiren();
    if (!played) {
      _toast('Siren is muted: switch your phone out of silent or vibrate.');
    }
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF7F2FF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Clear progress history?'),
        content: const Text(
          'This permanently deletes your counts and streak from this phone. '
          'Your account list stays. This can\u2019t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await appState.clearHistory();
      _toast('Progress history cleared.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 18),
        _group([
          _SwitchRow(
            icon: Icons.notifications_none_rounded,
            title: 'Gentle reminders',
            subtitle: 'Show the pause card when a target is searched',
            value: _reminders,
            onChanged: (v) => setState(() => _reminders = v),
          ),
          ListenableBuilder(
            listenable: appState,
            builder: (context, _) => _SwitchRow(
              icon: Icons.campaign_outlined,
              title: 'Siren sound',
              subtitle: 'A short police siren with the card. Muted when your '
                  'phone is on silent or vibrate.',
              value: appState.sirenOn,
              onChanged: appState.setSiren,
            ),
          ),
          _NavRow(
            icon: Icons.volume_up_outlined,
            title: 'Test siren',
            subtitle: 'Plays for a few seconds at your media volume',
            onTap: _testSiren,
          ),
          _NavRow(
            icon: Icons.theater_comedy_outlined,
            title: 'Preview reminder',
            subtitle: 'See what the pause looks like',
            onTap: () => Navigator.of(context).push(
              PageRouteBuilder(
                opaque: false,
                transitionDuration: const Duration(milliseconds: 350),
                pageBuilder: (_, _, _) => const ReminderScreen(),
                transitionsBuilder: (_, a, _, c) =>
                    FadeTransition(opacity: a, child: c),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        _group([
          ListenableBuilder(
            listenable: appState,
            builder: (context, _) => _NavRow(
              icon: Icons.accessibility_new_rounded,
              title: 'Accessibility permission',
              subtitle: appState.accessibilityEnabled
                  ? 'On \u2013 Unstalk can notice searches'
                  : 'Off \u2013 tap to turn on',
              onTap: () => showAccessibilityDisclosure(context),
            ),
          ),
          _NavRow(
            icon: Icons.delete_outline_rounded,
            title: 'Clear progress history',
            subtitle: 'Deletes counts and streaks from this phone',
            onTap: _confirmClear,
          ),
          _NavRow(
            icon: Icons.lock_outline_rounded,
            title: 'Privacy',
            subtitle: 'Unstalk never reads or stores Instagram content',
            onTap: () => _toast('Privacy policy arrives in Phase 8.'),
          ),
        ]),
        const SizedBox(height: 16),
        _group([
          _NavRow(
            icon: Icons.logout_rounded,
            title: 'Log out',
            subtitle: null,
            danger: true,
            onTap: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
            ),
          ),
        ]),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'Unstalk 1.0.0',
            style: TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _group(List<Widget> children) => SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: children),
      );
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;
  const _NavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.ink;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: danger ? AppColors.danger : AppColors.primary),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, color: color),
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: const TextStyle(fontSize: 13)),
      trailing: danger
          ? null
          : const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 13)),
      value: value,
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.primary,
      onChanged: onChanged,
    );
  }
}
