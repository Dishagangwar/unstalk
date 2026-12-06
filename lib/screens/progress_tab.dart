import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../state/progress_stats.dart';
import '../theme/app_theme.dart';
import '../widgets/form_widgets.dart';

/// Real progress, computed on this device from recorded interventions.
class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key});

  static const _weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final s = appState.stats;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text('Your progress',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Small pauses add up.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),
            _StreakCard(stats: s),
            const SizedBox(height: 16),
            _WeekChart(stats: s, letters: _weekdayLetters),
            const SizedBox(height: 16),
            _Totals(stats: s),
            const SizedBox(height: 16),
            const _HonestyNote(),
          ],
        );
      },
    );
  }
}

class _StreakCard extends StatelessWidget {
  final ProgressStats stats;
  const _StreakCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final started = stats.protectionStarted;
    final days = stats.calmStreakDays;
    final title = !started
        ? 'No streak yet'
        : '$days calm ${days == 1 ? 'day' : 'days'}';
    final subtitle = !started
        ? 'Add an account and keep protection on to begin.'
        : stats.continuedAnyway > 0
            ? 'Since your last “Continue anyway”'
            : 'Since protection began · ${stats.daysProtected} '
                '${stats.daysProtected == 1 ? 'day' : 'days'} protected';

    return SoftCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF9C7BEA), AppColors.primaryDark],
              ),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  final ProgressStats stats;
  final List<String> letters;
  const _WeekChart({required this.stats, required this.letters});

  @override
  Widget build(BuildContext context) {
    final values = stats.caughtLast7;
    final maxV = values.reduce((a, b) => a > b ? a : b);

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Searches caught this week',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stats.hasEventsThisWeek
                ? 'Times the pause card appeared, per day.'
                : 'Nothing caught in the last 7 days.',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          values[i] > 0 ? '${values[i]}' : '',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(
                            end: maxV == 0 ? 0 : values[i] / maxV,
                          ),
                          duration: Duration(milliseconds: 450 + i * 70),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => Container(
                            width: 22,
                            // A thin stub for zero keeps the baseline visible.
                            height: 4 + 90 * v,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              gradient: values[i] > 0
                                  ? const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF9C7BEA),
                                        AppColors.primaryDark,
                                      ],
                                    )
                                  : null,
                              color: values[i] > 0
                                  ? null
                                  : AppColors.lavenderMid,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          letters[stats.last7Days[i].weekday - 1],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                i == values.length - 1 ? FontWeight.w800 : null,
                            color: i == values.length - 1
                                ? AppColors.ink
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  final ProgressStats stats;
  const _Totals({required this.stats});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('Searches caught', stats.caught, Icons.search_rounded),
      ('Pauses started', stats.pausesStarted, Icons.pause_circle_outline_rounded),
      ('Pauses completed', stats.pausesCompleted, Icons.check_circle_outline_rounded),
      ('Went back', stats.wentBack, Icons.arrow_back_rounded),
      ('Continued anyway', stats.continuedAnyway, Icons.arrow_forward_rounded),
      ('Closed the search', stats.walkedAway, Icons.logout_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('All time', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.9,
          children: [
            for (final t in tiles)
              SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(t.$3, color: AppColors.primary, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${t.$2}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            t.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HonestyNote extends StatelessWidget {
  const _HonestyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavenderMid.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'These counts are kept only on this phone and record what '
              'happened, not usernames. A pause is a moment of awareness, '
              'not proof of change. You can delete this history in Settings.',
              style: TextStyle(fontSize: 13, color: AppColors.ink, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
