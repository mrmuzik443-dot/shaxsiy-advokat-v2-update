import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/legal_request_detail_page.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/lawyer_legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_section_header.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/relative_time_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class LawyerIncomingRequestsSection extends ConsumerWidget {
  const LawyerIncomingRequestsSection({
    super.key,
    this.isLocked = false,
    this.onLockedTap,
    this.onViewAllTap,
  });

  final bool isLocked;
  final VoidCallback? onLockedTap;
  final VoidCallback? onViewAllTap;

  static const _maxPreview = 3;

  void _openDetail(BuildContext context, LegalRequest request) {
    if (isLocked) {
      onLockedTap?.call();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LegalRequestDetailPage(request: request),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(lawyerLegalRequestRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LawyerSectionHeader(
          title: 'Yangi murojaatlar',
          actionLabel: 'Barchasi',
          onActionTap: isLocked ? onLockedTap : onViewAllTap,
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<LegalRequest>>(
          stream: repository.watchPendingRequests(),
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

            final requests = snapshot.data ?? const [];

            if (requests.isEmpty) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                decoration: _cardDecoration(),
                child: const Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 40,
                      color: HomeColors.mutedText,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Hozircha yangi murojaatlar mavjud emas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.mutedText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              );
            }

            final preview = requests.take(_maxPreview).toList();

            return Container(
              decoration: _cardDecoration(),
              child: Column(
                children: [
                  for (var i = 0; i < preview.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 16,
                        endIndent: 16,
                        color: HomeColors.mutedText.withValues(alpha: 0.10),
                      ),
                    LawyerRequestRow(
                      request: preview[i],
                      onTap: () => _openDetail(context, preview[i]),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  static BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: HomeColors.cardSurface,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

/// Compact request row: initials avatar, client name, category, relative
/// time, "Yangi" badge and a chevron. Used on the lawyer dashboard.
class LawyerRequestRow extends StatelessWidget {
  const LawyerRequestRow({
    super.key,
    required this.request,
    required this.onTap,
  });

  final LegalRequest request;
  final VoidCallback onTap;

  String get _initials {
    final parts = request.clientName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: HomeColors.avatarBackground,
                shape: BoxShape.circle,
              ),
              child: Text(
                _initials,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.burgundy,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    request.clientName.isEmpty
                        ? 'Mijoz'
                        : request.clientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                      height: 1.2,
                    ),
                  ),
                  if (request.category.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      request.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: HomeColors.mutedText,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatRelativeTime(request.createdAt),
              style: const TextStyle(
                fontSize: 10.5,
                color: HomeColors.mutedText,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: HomeColors.burgundy.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Yangi',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.burgundy,
                ),
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: HomeColors.mutedText,
            ),
          ],
        ),
      ),
    );
  }
}
