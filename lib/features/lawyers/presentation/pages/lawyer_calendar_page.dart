import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_empty_state.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/models/calendar_event.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/data/repositories/firestore_calendar_repository.dart';
import 'package:shaxsiy_advokat_v2/features/calendar/presentation/utils/calendar_event_icons.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_briefing_detail_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class LawyerCalendarPage extends StatelessWidget {
  const LawyerCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = FirestoreCalendarRepository();

    return ColoredBox(
      color: HomeColors.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Kalendar',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Bugungi reja',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<CalendarEvent>>(
                stream: repository.watchTodayEvents(),
                builder: (context, snapshot) {
                  if (isProfileStreamLoading(snapshot)) {
                    return const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: HomeColors.burgundy,
                      ),
                    );
                  }

                  final events = snapshot.data ?? const [];
                  if (events.isEmpty) {
                    return const CabinetEmptyState(
                      icon: Icons.event_busy_outlined,
                      message: 'Bugun rejalashtirilgan ishlar mavjud emas',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return Material(
                        color: HomeColors.cardSurface,
                        borderRadius:
                            BorderRadius.circular(HomeLayout.cardRadius),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LawyerBriefingDetailPage(
                                  title: event.title,
                                  description: event.description,
                                  timeLabel: event.timeLabel,
                                ),
                              ),
                            );
                          },
                          borderRadius:
                              BorderRadius.circular(HomeLayout.cardRadius),
                          child: Ink(
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(HomeLayout.cardRadius),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: HomeColors.burgundy
                                          .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      calendarEventIcon(event.type),
                                      color: HomeColors.burgundy,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          event.title,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: HomeColors.titleText,
                                          ),
                                        ),
                                        if (event.description.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            event.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: HomeColors.mutedText,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    event.timeLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: HomeColors.burgundy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
