import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_item.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

class LawyerListCard extends StatelessWidget {
  const LawyerListCard({
    super.key,
    required this.lawyer,
    required this.onViewProfile,
    required this.onAssignWork,
    this.isBookmarked = false,
    this.onBookmarkToggle,
  });

  final Lawyer lawyer;
  final VoidCallback onViewProfile;
  final VoidCallback onAssignWork;
  final bool isBookmarked;
  final VoidCallback? onBookmarkToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(lawyer: lawyer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (lawyer.isPro) ...[
                            _ProBadge(),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    lawyer.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: HomeColors.titleText,
                                    ),
                                  ),
                                ),
                                if (lawyer.isVerified) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 16,
                                    color: Colors.blue.shade600,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (lawyer.specialization.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          lawyer.specialization,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: HomeColors.subtitleText,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      _RatingRow(lawyer: lawyer),
                      const SizedBox(height: 4),
                      _MetaLine(
                        icon: Icons.shield_outlined,
                        label: '${lawyer.experience} yillik tajriba',
                      ),
                      if (lawyer.locationLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        _MetaLine(
                          icon: Icons.location_on_outlined,
                          label: lawyer.locationLabel,
                        ),
                      ],
                      const SizedBox(height: 4),
                      _MetaLine(
                        icon: Icons.circle,
                        iconSize: 8,
                        iconColor: lawyer.isOnline
                            ? const Color(0xFF2E7D32)
                            : HomeColors.mutedText,
                        label: lawyer.isOnline ? 'Onlayn' : 'Offline',
                        labelColor: lawyer.isOnline
                            ? const Color(0xFF2E7D32)
                            : HomeColors.mutedText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _PricingColumn(
                  lawyer: lawyer,
                  isBookmarked: isBookmarked,
                  onBookmarkToggle: onBookmarkToggle,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: HomeColors.burgundy.withValues(alpha: 0.08)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _StatChip(
                  icon: Icons.work_outline_rounded,
                  label: lawyer.completedCases > 0
                      ? '${lawyer.completedCases} ta muvaffaqiyatli ish'
                      : 'Tajribali advokat',
                ),
                if (_freeConsultLabel(lawyer.services.chat) != null)
                  _StatChip(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: _freeConsultLabel(lawyer.services.chat)!,
                  ),
                if (lawyer.services.video.enabled)
                  const _StatChip(
                    icon: Icons.videocam_outlined,
                    label: 'Videomuloqot mavjud',
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onViewProfile,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HomeColors.burgundy,
                      side: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.35),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Profilni ko\'rish',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: onAssignWork,
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeColors.burgundy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'Advokatga ish topshirish',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String? _freeConsultLabel(LawyerServiceItem chat) {
    if (!chat.enabled) return null;
    if (chat.firstConsultationFree || chat.freeMinutes > 0) {
      final minutes = chat.freeMinutes > 0 ? chat.freeMinutes : 15;
      return 'Bepul maslahat: $minutes daqiqagacha';
    }
    return null;
  }
}

class _ProBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            HomeColors.gold.withValues(alpha: 0.95),
            HomeColors.gold.withValues(alpha: 0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'Pro',
        style: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.lawyer});

  final Lawyer lawyer;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_rounded, size: 14, color: HomeColors.gold),
        const SizedBox(width: 4),
        Text(
          lawyer.hasRating
              ? '${lawyer.ratingLabel}${lawyer.showReviewCount ? ' (${lawyer.reviewCount} ta fikr)' : ''}'
              : lawyer.ratingLabel,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: HomeColors.titleText,
          ),
        ),
      ],
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.icon,
    required this.label,
    this.iconSize = 13,
    this.iconColor,
    this.labelColor,
  });

  final IconData icon;
  final String label;
  final double iconSize;
  final Color? iconColor;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: iconSize, color: iconColor ?? HomeColors.mutedText),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: labelColor ?? HomeColors.mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _PricingColumn extends StatelessWidget {
  const _PricingColumn({
    required this.lawyer,
    required this.isBookmarked,
    this.onBookmarkToggle,
  });

  final Lawyer lawyer;
  final bool isBookmarked;
  final VoidCallback? onBookmarkToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (onBookmarkToggle != null)
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: onBookmarkToggle,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_outline_rounded,
                  color: isBookmarked ? HomeColors.burgundy : HomeColors.mutedText,
                  size: 20,
                ),
              ),
            ),
          const Text(
            'Xizmat narxi',
            style: TextStyle(
              fontSize: 10,
              color: HomeColors.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          ..._serviceRows(lawyer),
        ],
      ),
    );
  }

  List<Widget> _serviceRows(Lawyer lawyer) {
    final rows = <Widget>[];
    final chat = lawyer.services.chat;
    if (chat.enabled &&
        (chat.firstConsultationFree || chat.freeMinutes > 0)) {
      final minutes = chat.freeMinutes > 0 ? chat.freeMinutes : 15;
      rows.add(_ServiceRow(
        icon: Icons.chat_bubble_outline_rounded,
        label: 'Bepul maslahat: $minutes daqiqa',
      ));
    }
    if (lawyer.services.video.enabled && lawyer.services.video.price > 0) {
      rows.add(_ServiceRow(
        icon: Icons.videocam_outlined,
        label:
            'Video maslahat: ${_formatPrice(lawyer.services.video.price)} / 1 soat',
      ));
    }
    if (lawyer.services.offline.enabled && lawyer.services.offline.price > 0) {
      rows.add(_ServiceRow(
        icon: Icons.person_outline_rounded,
        label:
            'Ofisda qabul: ${_formatPrice(lawyer.services.offline.price)} / 1 soat',
      ));
    }
    if (rows.isEmpty && lawyer.priceFrom > 0) {
      rows.add(_ServiceRow(
        icon: Icons.payments_outlined,
        label: '${_formatPrice(lawyer.priceFrom)} dan',
      ));
    }
    return rows;
  }

  static String _formatPrice(double price) {
    final digits = price.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final position = digits.length - i;
      buffer.write(digits[i]);
      if (position > 1 && position % 3 == 1) buffer.write('.');
    }
    return "${buffer.toString()} so'm";
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 12, color: HomeColors.mutedText),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 9.5,
                color: HomeColors.subtitleText,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: HomeColors.mutedText),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            color: HomeColors.mutedText,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.lawyer});

  final Lawyer lawyer;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: HomeLayout.lawyerAvatarSize + 4,
          height: HomeLayout.lawyerAvatarSize + 4,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: HomeColors.burgundy.withValues(alpha: 0.12),
              width: 2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: lawyer.hasPhoto
              ? Image.network(
                  lawyer.photoUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _defaultAvatar(),
                )
              : _defaultAvatar(),
        ),
        if (lawyer.isOnline)
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _defaultAvatar() {
    return Container(
      color: HomeColors.avatarBackground,
      child: const Icon(
        Icons.person_rounded,
        color: HomeColors.burgundy,
        size: 28,
      ),
    );
  }
}
