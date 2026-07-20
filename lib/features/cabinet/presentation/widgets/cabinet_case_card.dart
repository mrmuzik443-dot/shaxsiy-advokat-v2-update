import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/providers/cabinet_providers.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/relative_time_formatter.dart';

class CabinetCaseCard extends ConsumerWidget {
  const CabinetCaseCard({
    super.key,
    required this.legalCase,
    required this.onOpen,
  });

  final LegalCase legalCase;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = CaseStatus.colorFor(legalCase.status);
    final statusLabel = CaseStatus.labelFor(legalCase.status);
    // Prefer the denormalized summary on the case doc (single source of truth
    // for the cabinet list); fall back to the conversation doc for legacy
    // cases created before denormalization existed.
    final conversationAsync = ref.watch(caseConversationProvider(legalCase.id));
    final conversation = conversationAsync.asData?.value;
    final lastMessage = legalCase.lastMessage.trim().isNotEmpty
        ? legalCase.lastMessage.trim()
        : (conversation?.lastMessage.trim() ?? '');
    final lastMessageAt =
        legalCase.lastMessageTime ?? conversation?.lastMessageAt;
    final createdAt = legalCase.createdAt ?? legalCase.updatedAt;
    final displayCaseNumber = CabinetFormatters.formatCaseNumber(
      legalCase.caseNumber.isNotEmpty ? legalCase.caseNumber : legalCase.id,
    );

    // The card is shared by the client and lawyer cabinets; only the shown
    // counterparty differs. If the current user is the assigned lawyer we show
    // the client, otherwise we show the lawyer.
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final viewerIsLawyer =
        currentUid != null && currentUid == legalCase.lawyerId;
    final counterpartyName = viewerIsLawyer
        ? (legalCase.clientName.trim().isNotEmpty
            ? legalCase.clientName
            : 'Mijoz')
        : (legalCase.lawyerName.trim().isNotEmpty
            ? legalCase.lawyerName
            : 'Advokat tayinlanmagan');
    final counterpartyRole = viewerIsLawyer ? 'Mijoz' : 'Advokat';
    final counterpartyPhoto =
        viewerIsLawyer ? legalCase.clientPhotoUrl : legalCase.lawyerPhotoUrl;
    final unreadCount =
        viewerIsLawyer ? legalCase.unreadLawyer : legalCase.unreadClient;

    return Material(
      color: HomeColors.cardSurface,
      elevation: 0,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(
              color: HomeColors.burgundy.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 4,
                    color: statusColor,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _StatusBadge(
                                color: statusColor,
                                label: statusLabel,
                              ),
                              const Spacer(),
                              if (displayCaseNumber.isNotEmpty)
                                Text(
                                  displayCaseNumber,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: HomeColors.mutedText,
                                  ),
                                ),
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert_rounded,
                                  size: 18,
                                  color: HomeColors.mutedText,
                                ),
                                padding: EdgeInsets.zero,
                                onSelected: (value) {
                                  if (value == 'open') onOpen();
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'open',
                                    child: Text('Ochish'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (legalCase.category.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              legalCase.category,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: HomeColors.burgundy.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            legalCase.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: HomeColors.titleText,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: HomeColors.avatarBackground,
                                backgroundImage:
                                    (counterpartyPhoto ?? '').isNotEmpty
                                        ? NetworkImage(counterpartyPhoto!)
                                        : null,
                                child: (counterpartyPhoto ?? '').isEmpty
                                    ? const Icon(
                                        Icons.person_rounded,
                                        size: 18,
                                        color: HomeColors.burgundy,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      counterpartyName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: HomeColors.titleText,
                                      ),
                                    ),
                                    Text(
                                      counterpartyRole,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: HomeColors.mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 14,
                                color: HomeColors.mutedText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                CabinetFormatters.formatDate(createdAt),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: HomeColors.mutedText,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 12,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                color: HomeColors.mutedText
                                    .withValues(alpha: 0.35),
                              ),
                              const Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: HomeColors.mutedText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Yaratilgan: ${CabinetFormatters.formatTime(createdAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: HomeColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: CaseStatus.backgroundFor(legalCase.status),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 16,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: HomeColors.titleText
                                            .withValues(alpha: 0.85),
                                        height: 1.35,
                                      ),
                                      children: [
                                        const TextSpan(
                                          text: 'Oxirgi xabar: ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        TextSpan(
                                          text: lastMessage.isNotEmpty
                                              ? lastMessage
                                              : 'Hali xabar yo\'q',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (lastMessageAt != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    formatRelativeTime(lastMessageAt),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                                if (unreadCount > 0) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: HomeColors.burgundy,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      unreadCount > 99 ? '99+' : '$unreadCount',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: onOpen,
                              style: TextButton.styleFrom(
                                foregroundColor: HomeColors.burgundy,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Ochish',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(Icons.chevron_right_rounded, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
