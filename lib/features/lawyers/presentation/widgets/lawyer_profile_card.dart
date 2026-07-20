import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_dashboard_emblems.dart';

class LawyerProfileCard extends StatelessWidget {
  const LawyerProfileCard({
    super.key,
    required this.lawyerName,
    this.lawyerProfile,
    this.isLoading = false,
    this.isLimitedMode = false,
    this.completionPercent = 0,
    this.statusLabel = 'Tekshiruv kutilmoqda',
    this.onViewProfile,
  });

  final String lawyerName;
  final LawyerProfile? lawyerProfile;
  final bool isLoading;
  final bool isLimitedMode;
  final int completionPercent;
  final String statusLabel;
  final VoidCallback? onViewProfile;

  String get _displayName {
    final name = lawyerProfile?.fullName.trim().isNotEmpty == true
        ? lawyerProfile!.fullName
        : lawyerName.trim();
    if (name.isEmpty) return 'Advokat';
    return name[0].toUpperCase() + name.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 18,
        vertical: isLimitedMode ? 16 : 18,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF5B0F1D),
            Color(0xFF6B0F1D),
          ],
        ),
        borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
        boxShadow: [
          BoxShadow(
            color: HomeColors.burgundy.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: isLimitedMode ? _buildLimitedContent() : _buildApprovedContent(),
    );
  }

  Widget _buildAvatar({double size = 64}) {
    final avatarUrl = lawyerProfile?.avatarUrl ?? '';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: HomeColors.gold.withValues(alpha: 0.75),
          width: 2,
        ),
        color: Colors.white.withValues(alpha: 0.1),
      ),
      clipBehavior: Clip.antiAlias,
      child: avatarUrl.isNotEmpty
          ? Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _avatarFallback(size),
            )
          : _avatarFallback(size),
    );
  }

  Widget _avatarFallback(double size) {
    return Icon(
      Icons.person_rounded,
      color: Colors.white.withValues(alpha: 0.9),
      size: size * 0.44,
    );
  }

  Widget _buildApprovedContent() {
    final rating = lawyerProfile?.rating ?? 0;
    final reviewCount = lawyerProfile?.reviewCount ?? 0;
    final ratingLabel = reviewCount > 0
        ? '${rating.toStringAsFixed(1)} ($reviewCount ta baho)'
        : rating > 0
            ? rating.toStringAsFixed(1)
            : '—';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildAvatar(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                Text(
                  _displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    height: 1.15,
                    fontFamily: 'Georgia',
                  ),
                ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: HomeColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: HomeColors.gold.withValues(alpha: 0.42),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: HomeColors.gold,
                      size: 12,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Advokat',
                      style: TextStyle(
                        color: HomeColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: HomeColors.gold,
                    size: 15,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      ratingLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (!isLoading) ...[
                const SizedBox(height: 8),
                _CompletionBadge(percent: completionPercent),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        _ViewProfileBadge(onTap: onViewProfile),
      ],
    );
  }

  Widget _buildLimitedContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildAvatar(size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isLoading)
                    const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  else
                    Text(
                      _displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'Advokat',
                    style: TextStyle(
                      color: HomeColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Profil tayyor emas',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Status: $statusLabel',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: completionPercent / 100,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  color: HomeColors.gold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$completionPercent%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompletionBadge extends StatelessWidget {
  const _CompletionBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final clamped = percent.clamp(0, 100);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: clamped / 100,
                strokeWidth: 2.4,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(HomeColors.gold),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Profil to\'ldirilgan: $clamped%',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ViewProfileBadge extends StatelessWidget {
  const _ViewProfileBadge({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 84,
        height: 84,
        child: CustomPaint(
          painter: _DashedCirclePainter(
            color: HomeColors.gold.withValues(alpha: 0.6),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const LawyerLegalEmblem(size: 34),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Profilni\nko\'rish',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 12,
                    color: Colors.white.withValues(alpha: 0.92),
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

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 1;
    const dashCount = 34;
    final sweep = (2 * math.pi) / dashCount;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (var i = 0; i < dashCount; i++) {
      final start = i * sweep;
      canvas.drawArc(rect, start, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}
