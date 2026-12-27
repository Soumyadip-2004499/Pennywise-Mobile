import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

class AlertsSheet extends StatelessWidget {
  const AlertsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 48, 12, 12),
      child: LiquidGlassCard(
        enableBlur: true,
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.all(18),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        'Spending Alerts',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : PennyColors.lightText,
                        ),
                      ),
                      if (state.unreadAlertsCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: PennyColors.rose.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${state.unreadAlertsCount} new',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: PennyColors.rose,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (state.alerts.isNotEmpty)
                    Row(
                      children: [
                        TextButton(
                          onPressed: state.markAllAlertsAsRead,
                          child: const Text(
                            'Mark read',
                            style: TextStyle(
                              fontSize: 12,
                              color: PennyColors.emerald,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: state.clearAlerts,
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18, color: PennyColors.slateMuted),
                        ),
                      ],
                    )
                  else
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (state.alerts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline_rounded,
                          size: 40, color: PennyColors.emerald),
                      SizedBox(height: 10),
                      Text(
                        'All clear! You are well within your budget limits.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: PennyColors.slateMuted),
                      ),
                    ],
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: state.alerts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final alert = state.alerts[idx];
                      final isExc = alert.threshold >= 100;
                      final col = isExc
                          ? PennyColors.rose
                          : (alert.threshold >= 90
                              ? PennyColors.amber
                              : PennyColors.emerald);

                      return GestureDetector(
                        onTap: () => state.markAlertAsRead(alert.id),
                        child: Opacity(
                          opacity: alert.read ? 0.58 : 1.0,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.black.withValues(alpha: 0.03),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: col.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    isExc
                                        ? Icons.error_outline_rounded
                                        : Icons.warning_amber_rounded,
                                    color: col,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${alert.categoryName} (${alert.percent}%)',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            formatDateDisplay(
                                              alert.date.split('T').first,
                                              dateFormat:
                                                  state.settings.dateFormat,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: PennyColors.slateMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        isExc
                                            ? 'Budget limit exceeded.'
                                            : 'Reached ${alert.threshold}% of limit.',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: PennyColors.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
