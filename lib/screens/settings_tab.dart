import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/form_widgets.dart';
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
          _NavRow(
            icon: Icons.accessibility_new_rounded,
            title: 'Accessibility permission',
            subtitle: 'Needed to notice searches inside Instagram',
            onTap: () => _toast('Connected to Android settings in Phase 5.'),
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
