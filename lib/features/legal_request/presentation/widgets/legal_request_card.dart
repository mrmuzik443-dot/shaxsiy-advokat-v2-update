import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/relative_time_formatter.dart';

class LegalRequestCard extends StatelessWidget {
  const LegalRequestCard({
    super.key,
    required this.request,
    required this.onTap,
  });

  final LegalRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.cardSurface,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      elevation: 0.5,
      shadowColor: Colors.black.withValues(alpha: 0.05),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (request.isDirect)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HomeColors.burgundy.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Shaxsiy',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: HomeColors.burgundy,
                        ),
                      ),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HomeColors.mutedText.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Ommaviy',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: HomeColors.mutedText,
                        ),
                      ),
                    ),
                  if (request.category.isNotEmpty)
                    Expanded(
                      child: Text(
                        request.category,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.burgundy.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                  height: 1.25,
                ),
              ),
              if (request.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  request.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HomeColors.mutedText,
                    height: 1.35,
                  ),
                ),
              ],
              if (request.budget != null && request.budget! > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Byudjet: ${CabinetFormatters.formatAmount(request.budget!)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.burgundy,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: HomeColors.mutedText,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      request.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: HomeColors.mutedText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: HomeColors.mutedText,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formatRelativeTime(request.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: HomeColors.mutedText,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.attach_file_rounded,
                    size: 14,
                    color: HomeColors.mutedText,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${request.filesCount} ta fayl',
                    style: const TextStyle(
                      fontSize: 12,
                      color: HomeColors.mutedText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
