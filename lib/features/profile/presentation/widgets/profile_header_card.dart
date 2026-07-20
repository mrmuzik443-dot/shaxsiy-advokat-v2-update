import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_formatters.dart';

class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({
    super.key,
    required this.profile,
  });

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _Avatar(profile: profile),
          const SizedBox(height: 14),
          Text(
            profile.fullName.isEmpty ? 'Foydalanuvchi' : profile.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: HomeColors.titleText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ProfileFormatters.formatPhone(profile.phone),
            style: const TextStyle(
              fontSize: 14,
              color: HomeColors.mutedText,
            ),
          ),
          const SizedBox(height: 10),
          _RoleBadge(role: profile.role),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: const BoxDecoration(
        color: HomeColors.avatarBackground,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: profile.hasPhoto
          ? Image.network(
              profile.photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _defaultAvatar(),
            )
          : _defaultAvatar(),
    );
  }

  Widget _defaultAvatar() {
    return const Icon(
      Icons.person_rounded,
      size: 44,
      color: HomeColors.burgundy,
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: HomeColors.burgundy.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: HomeColors.burgundy.withValues(alpha: 0.15),
        ),
      ),
      child: Text(
        _roleLabel(role),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: HomeColors.burgundy,
        ),
      ),
    );
  }

  String _roleLabel(String role) {
    if (role == UserRoles.lawyer) return UserRoles.lawyer;
    if (role == UserRoles.admin) return UserRoles.admin;
    return UserRoles.client;
  }
}
