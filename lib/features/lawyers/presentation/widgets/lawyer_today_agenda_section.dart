import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/models/calendar_event.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/repositories/firestore_calendar_repository.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/presentation/utils/calendar_event_icons.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_briefing_detail_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_section_header.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class LawyerTodayAgendaSection extends StatefulWidget {
  const LawyerTodayAgendaSection({
    super.key,
    required this.lawyerId,
    this.isLocked = false,
    this.onLockedTap,
    this.onViewAllTap,
  });

  final String lawyerId;
  final bool isLocked;
  final VoidCallback? onLockedTap;
  final VoidCallback? onViewAllTap;

  @override
  State<LawyerTodayAgendaSection> createState() =>
      _LawyerTodayAgendaSectionState();
}

class _LawyerTodayAgendaSectionState extends State<LawyerTodayAgendaSection> {
  final _calendarRepository = FirestoreCalendarRepository();

  static const _timeWidth = 42.0;
  static const _timelineWidth = 34.0;
  static const _iconSize = 28.0;
  static const _dotSize = 6.0;
  static const _rowHeight = 52.0;

  double get _timelineCenterX => _timeWidth + (_timelineWidth / 2);

  void _openDetail(BuildContext context, CalendarEvent event) {
    if (widget.isLocked) {
      widget.onLockedTap?.call();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LawyerBriefingDetailPage(
          title: event.title,
          description: event.description,
          timeLabel: event.timeLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LawyerSectionHeader(
          title: 'Bugungi reja',
          actionLabel: 'Barchasi',
          onActionTap: widget.isLocked ? widget.onLockedTap : widget.onViewAllTap,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
          decoration: BoxDecoration(
            color: HomeColors.cardSurface,
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: StreamBuilder<List<CalendarEvent>>(
            stream: _calendarRepository.watchTodayEvents(),
            builder: (context, snapshot) {
              if (isProfileStreamLoading(snapshot)) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: HomeColors.burgundy,
                    ),
                  ),
                );
              }

              final events = snapshot.data ?? const [];

              if (events.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: HomeColors.burgundy.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.calendar_today_rounded,
                          color: HomeColors.burgundy,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Bugun rejalashtirilgan ishlar mavjud emas.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: HomeColors.titleText,
                                height: 1.25,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Sudlar, uchrashuvlar va eslatmalar shu yerda ko\'rinadi.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: HomeColors.mutedText,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _OpenCalendarButton(
                        onTap: widget.isLocked
                            ? widget.onLockedTap
                            : widget.onViewAllTap,
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  Stack(
                    children: [
                      if (events.length > 1)
                        Positioned(
                          left: _timelineCenterX - 0.5,
                          top: _rowHeight / 2,
                          bottom: _rowHeight / 2,
                          child: Container(
                            width: 1,
                            color: HomeColors.burgundy.withValues(alpha: 0.16),
                          ),
                        ),
                      Column(
                        children: [
                          for (final event in events)
                            _AgendaRow(
                              event: event,
                              isLocked: widget.isLocked,
                              onTap: () => _openDetail(context, event),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (events.isNotEmpty)
                    InkWell(
                      onTap:
                          widget.isLocked ? widget.onLockedTap : widget.onViewAllTap,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Barcha rejani ko'rish",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color:
                                    HomeColors.burgundy.withValues(alpha: 0.88),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 17,
                              color:
                                  HomeColors.burgundy.withValues(alpha: 0.88),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({
    required this.event,
    required this.isLocked,
    required this.onTap,
  });

  final CalendarEvent event;
  final bool isLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: _LawyerTodayAgendaSectionState._rowHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: _LawyerTodayAgendaSectionState._timeWidth,
              child: Text(
                event.timeLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.titleText,
                  height: 1,
                ),
              ),
            ),
            SizedBox(
              width: _LawyerTodayAgendaSectionState._timelineWidth,
              height: _LawyerTodayAgendaSectionState._iconSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: _LawyerTodayAgendaSectionState._dotSize,
                    height: _LawyerTodayAgendaSectionState._dotSize,
                    decoration: const BoxDecoration(
                      color: HomeColors.burgundy,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: _LawyerTodayAgendaSectionState._iconSize,
                    height: _LawyerTodayAgendaSectionState._iconSize,
                    decoration: BoxDecoration(
                      color: HomeColors.burgundy.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      calendarEventIcon(event.type),
                      color: HomeColors.burgundy,
                      size: 15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.titleText,
                      height: 1.15,
                    ),
                  ),
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      event.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: HomeColors.mutedText,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EDE4),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Bugun',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.burgundy,
                ),
              ),
            ),
            if (isLocked)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 14,
                  color: HomeColors.mutedText,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OpenCalendarButton extends StatelessWidget {
  const _OpenCalendarButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.burgundy,
      borderRadius: BorderRadius.circular(HomeLayout.buttonRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.buttonRadius),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Text(
            'Kalendar ochish',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
