import 'package:flutter/material.dart';
import '../../state/air5_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  final Air5Controller ctrl;
  const StatsScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final u = ctrl.usage;
        final drain = u.drainPerHour;
        final lifeHrs = (drain != null && drain > 0) ? (100.0 / drain) : null;
        final days = u.last7Days();
        final maxMin = days
            .map((e) => e.value)
            .fold<int>(1, (a, b) => a > b ? a : b);

        return SubPageScaffold(
          title: 'Usage Stats',
          children: [
            // Cumulative L / R total (matches Screenshot 3!)
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TOTAL LISTENING', style: AppText.sectionCaps),
                      const PillBadge(text: 'Local Only'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cardInner,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const LrCircle('L', size: 22),
                              const SizedBox(width: 10),
                              Text(
                                fmtDuration(ctrl.hwTotalLeftMinutes ?? u.totalLeftMinutes),
                                style: const TextStyle(
                                  fontFamily: AppText.mono,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cardInner,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const LrCircle('R', size: 22),
                              const SizedBox(width: 10),
                              Text(
                                fmtDuration(ctrl.hwTotalRightMinutes ?? u.totalRightMinutes),
                                style: const TextStyle(
                                  fontFamily: AppText.mono,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _KvBox('Sessions', '${u.sessions.length}'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KvBox(
                          'Drain Rate',
                          drain != null ? '${drain.toStringAsFixed(1)}%/h' : '—',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KvBox(
                          'Est. Life',
                          lifeHrs != null ? '${lifeHrs.toStringAsFixed(1)}h' : '—',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Last connected: ${fmtTimeMs(u.lastConnectedMs)}',
                      style: AppText.rowDesc),
                  Text('Last disconnected: ${fmtTimeMs(u.lastDisconnectedMs)}',
                      style: AppText.rowDesc),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('LAST 7 DAYS (MINUTES)', style: AppText.sectionCaps),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 120,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: days.map((entry) {
                        final hFrac = entry.value / maxMin;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (entry.value > 0)
                                  Text(
                                    '${entry.value}',
                                    style: const TextStyle(
                                      fontFamily: AppText.mono,
                                      fontSize: 9,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                const SizedBox(height: 3),
                                Flexible(
                                  child: FractionallySizedBox(
                                    heightFactor: hFrac.clamp(0.04, 1.0),
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: entry.value > 0
                                            ? AppColors.blueBright
                                            : AppColors.circleIdle,
                                        borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(6),
                                          bottom: Radius.circular(2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  entry.key,
                                  style: const TextStyle(
                                    fontFamily: AppText.mono,
                                    fontSize: 9.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('RECENT SESSIONS', style: AppText.sectionCaps),
                      ActionButton(
                        label: 'Clear',
                        danger: true,
                        compact: true,
                        onTap: () => ctrl.usage.clear(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (u.sessions.isEmpty)
                    const Text('No completed sessions yet.', style: AppText.rowDesc)
                  else
                    ...u.sessions.reversed.take(10).map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(fmtTimeMs(s.startMs), style: AppText.monoMeta),
                              Text(
                                fmtDuration(s.durationMinutes),
                                style: const TextStyle(
                                  fontFamily: AppText.mono,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.bluePrimary,
                                ),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _KvBox extends StatelessWidget {
  final String k;
  final String v;
  const _KvBox(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cardInner,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
          const SizedBox(height: 2),
          Text(
            v,
            style: const TextStyle(
              fontFamily: AppText.mono,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
