import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';

class CaseCard extends StatelessWidget {
  const CaseCard({
    super.key,
    required this.legalCase,
    required this.onTap,
  });

  final LegalCase legalCase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = CaseStatus.colorFor(legalCase.status);
    final statusLabel = CaseStatus.labelFor(legalCase.status);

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
                  if (legalCase.caseNumber.isNotEmpty)
                    Expanded(
                      child: Text(
                        legalCase.caseNumber,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: HomeColors.burgundy.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: CaseStatus.backgroundFor(legalCase.status),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (legalCase.category.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  legalCase.category,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.burgundy.withValues(alpha: 0.85),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                legalCase.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.titleText,
                  height: 1.25,
                ),
              ),
              if (legalCase.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  legalCase.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HomeColors.mutedText,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (legalCase.clientName.isNotEmpty)
                _MetaRow(
                  icon: Icons.person_outline_rounded,
                  label: legalCase.clientName,
                ),
              if (legalCase.lawyerName.isNotEmpty) ...[
                const SizedBox(height: 4),
                _MetaRow(
                  icon: Icons.gavel_outlined,
                  label: legalCase.lawyerName,
                ),
              ],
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
                    CabinetFormatters.formatDate(
                      legalCase.createdAt ?? legalCase.updatedAt,
                    ),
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

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: HomeColors.mutedText),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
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
    );
  }
}
