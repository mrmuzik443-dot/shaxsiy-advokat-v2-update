import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/providers/cabinet_providers.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_case_filters.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/models/calendar_event.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/repositories/firestore_calendar_repository.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/lawyer_legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_section_header.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/providers/payment_providers.dart';

/// "Tezkor statistika" — four live Firestore-backed stat cards.
class LawyerQuickStatsSection extends ConsumerStatefulWidget {
  const LawyerQuickStatsSection({
    super.key,
    this.isLocked = false,
    this.onLockedTap,
    this.onActiveCasesTap,
    this.onNewRequestsTap,
    this.onTodayPlansTap,
    this.onIncomeTap,
  });

  final bool isLocked;
  final VoidCallback? onLockedTap;
  final VoidCallback? onActiveCasesTap;
  final VoidCallback? onNewRequestsTap;
  final VoidCallback? onTodayPlansTap;
  final VoidCallback? onIncomeTap;

  @override
  ConsumerState<LawyerQuickStatsSection> createState() =>
      _LawyerQuickStatsSectionState();
}

class _LawyerQuickStatsSectionState
    extends ConsumerState<LawyerQuickStatsSection> {
  final _calendarRepository = FirestoreCalendarRepository();

  void _handleTap(VoidCallback? action) {
    if (widget.isLocked) {
      widget.onLockedTap?.call();
      return;
    }
    action?.call();
  }

  // The income module is disabled for MVP: tapping the card never navigates.
  void _showIncomeUnavailable() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Daromadlar moduli keyingi yangilanishda qo\'shiladi.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final casesAsync = ref.watch(userCasesStreamProvider);
    final requestRepository = ref.watch(lawyerLegalRequestRepositoryProvider);

    final activeCount = casesAsync.maybeWhen(
      data: (cases) => cases.where(CabinetCaseFilters.isActive).length,
      orElse: () => null,
    );
    // Real, realtime current-month income from the `payments` ledger.
    final monthlyIncome = ref.watch(lawyerMonthlyIncomeProvider).asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LawyerSectionHeader(title: 'Tezkor statistika'),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.work_outline_rounded,
                  iconColor: HomeColors.burgundy,
                  label: 'Faol ishlarim',
                  value: activeCount?.toString() ?? '—',
                  onTap: () => _handleTap(widget.onActiveCasesTap),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StreamBuilder<List<LegalRequest>>(
                  stream: requestRepository.watchPendingRequests(),
                  builder: (context, snapshot) {
                    final count = snapshot.hasData
                        ? snapshot.data!.length.toString()
                        : '—';
                    return _StatCard(
                      icon: Icons.send_rounded,
                      iconColor: const Color(0xFFC9A14A),
                      label: 'Yangi murojaatlar',
                      value: count,
                      onTap: () => _handleTap(widget.onNewRequestsTap),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StreamBuilder<List<CalendarEvent>>(
                  stream: _calendarRepository.watchTodayEvents(),
                  builder: (context, snapshot) {
                    final count = snapshot.hasData
                        ? snapshot.data!.length.toString()
                        : '—';
                    return _StatCard(
                      icon: Icons.calendar_today_rounded,
                      iconColor: HomeColors.burgundy,
                      label: 'Bugungi rejalar',
                      value: count,
                      onTap: () => _handleTap(widget.onTodayPlansTap),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: const Color(0xFFC9A14A),
                  label: 'Oylik daromad',
                  value: monthlyIncome == null
                      ? '—'
                      : _groupThousands(monthlyIncome),
                  unit: monthlyIncome == null ? null : 'so\'m',
                  onTap: _showIncomeUnavailable,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _groupThousands(double value) {
    final digits = value.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onTap,
    this.unit,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.cardSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: HomeColors.cardSurface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 8, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: iconColor, size: 16),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: HomeColors.mutedText,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                      height: 1.1,
                    ),
                  ),
                ),
                if (unit != null)
                  Text(
                    unit!,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: HomeColors.mutedText,
                      height: 1.2,
                    ),
                  ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: HomeColors.burgundy.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      size: 14,
                      color: HomeColors.burgundy,
                    ),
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
