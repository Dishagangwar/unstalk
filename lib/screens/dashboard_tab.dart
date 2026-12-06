import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/form_widgets.dart';
import '../widgets/accessibility_prompt.dart';
import 'add_account_sheet.dart';
import 'manage_accounts_screen.dart';
import 'reminder_screen.dart';

class DashboardTab extends StatelessWidget {
  final VoidCallback onOpenSettings;
  const DashboardTab({super.key, required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                const Text(
                  'Unstalk',
                  style: TextStyle(
                    fontSize: 26,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    letterSpacing: -.5,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onOpenSettings,
                  icon: const Icon(
                    Icons.settings_outlined,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Your peace matters.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'You’re doing great!',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink.withValues(alpha: .8),
                  ),
            ),
            const SizedBox(height: 18),
            if (!appState.accessibilityEnabled) ...[
              _AccessibilityBanner(),
              const SizedBox(height: 14),
            ],
            _ProtectionCard(),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.calendar_month_rounded,
                    value: '${appState.stats.daysProtected}',
                    label: 'Days Protected',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _StatCard(
                    icon: Icons.shield_outlined,
                    value: '${appState.accounts.length}',
                    label: 'Accounts Blocked',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Features', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.verified_user_outlined,
              title: 'Account Protection',
              subtitle: 'Avoid selected accounts',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ManageAccountsScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.timer_outlined,
              title: 'Instagram Detox',
              subtitle: 'Limit your usage',
              onTap: () => Navigator.of(context).push(
                PageRouteBuilder(
                  opaque: false,
                  transitionDuration: const Duration(milliseconds: 350),
                  pageBuilder: (_, _, _) => const ReminderScreen(),
                  transitionsBuilder: (_, a, _, child) =>
                      FadeTransition(opacity: a, child: child),
                ),
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Add an Account',
              trailingIcon: Icons.add_rounded,
              height: 50,
              onPressed: () => showAddAccountSheet(context),
            ),
          ],
        );
      },
    );
  }
}

/// Shown until the accessibility permission is on: without it nothing is
/// watching, so the Protection switch alone would be misleading.
class _AccessibilityBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: const Color(0xFFFFF1DC),
      onTap: () => showAccessibilityDisclosure(context),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFFB36B00)),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Protection is paused. Turn on Unstalk in Accessibility '
              'settings so it can notice searches.',
              style: TextStyle(color: AppColors.ink, height: 1.3),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.ink),
        ],
      ),
    );
  }
}

class _ProtectionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final on = appState.protectionOn;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: on
              ? [const Color(0xFFD8F1EF), const Color(0xFFEAE4FB)]
              : [const Color(0xFFEDE8F7), const Color(0xFFF3EEFB)],
        ),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: on ? .15 : 0),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Icon(
              on ? Icons.verified_user_rounded : Icons.shield_outlined,
              key: ValueKey(on),
              size: 44,
              color: on ? AppColors.teal : AppColors.muted,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Protection',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  on ? 'ON' : 'OFF',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: on ? AppColors.teal : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: on,
            onChanged: appState.setProtection,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 26),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(end: double.parse(value)),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Text(
              '${v.round()}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lavenderMid.withValues(alpha: .7),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
        ],
      ),
    );
  }
}
