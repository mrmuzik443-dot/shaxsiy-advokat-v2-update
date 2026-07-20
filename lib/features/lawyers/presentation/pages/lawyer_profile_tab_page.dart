import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/login_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_my_profile_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_notifications_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_profile_menu_tile.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/help_center_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/providers/profile_providers.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/widgets/logout_dialog.dart';

class LawyerProfileTabPage extends ConsumerStatefulWidget {
  const LawyerProfileTabPage({
    super.key,
    this.onBack,
  });

  final VoidCallback? onBack;

  static const Color headerBurgundy = Color(0xFF6A0F1F);

  @override
  ConsumerState<LawyerProfileTabPage> createState() =>
      _LawyerProfileTabPageState();
}

class _LawyerProfileTabPageState extends ConsumerState<LawyerProfileTabPage> {
  final _lawyerRepository = FirestoreLawyerRepository();
  final _notificationRepository = FirestoreNotificationRepository();
  Stream<UserProfile?>? _profileStream;

  Stream<UserProfile?> get _stream =>
      _profileStream ??=
          ref.read(profileRepositoryProvider).watchCurrentUserProfile();

  void _openNotifications() {
    _openPage(const LawyerNotificationsPage());
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature — tez orada'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showLogoutDialog(context);
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(profileRepositoryProvider).signOut();
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openPage(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  void _openMyProfile() {
    _openPage(const LawyerMyProfilePage());
  }

  String _displayName(UserProfile? profile, LawyerProfile? lawyerProfile) {
    final lawyerName = lawyerProfile?.fullName.trim() ?? '';
    if (lawyerName.isNotEmpty) return lawyerName;
    final userName = profile?.fullName.trim() ?? '';
    if (userName.isEmpty) return 'Advokat';
    return userName;
  }

  String _ratingLabel(LawyerProfile? lawyerProfile) {
    final rating = lawyerProfile?.rating ?? 0;
    final reviewCount = lawyerProfile?.reviewCount ?? 0;
    if (reviewCount > 0) {
      return '${rating.toStringAsFixed(1)} ($reviewCount ta baho)';
    }
    if (rating > 0) return rating.toStringAsFixed(1);
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final topInset = MediaQuery.paddingOf(context).top;

    if (uid == null) {
      return const ColoredBox(
        color: HomeColors.background,
        child: Center(
          child: Text(
            'Profil ma\'lumotlari topilmadi.',
            style: TextStyle(color: HomeColors.mutedText),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: LawyerProfileTabPage.headerBurgundy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ColoredBox(
        color: HomeColors.background,
        child: StreamBuilder<LawyerProfile?>(
          stream: _lawyerRepository.watchLawyerProfile(uid),
          builder: (context, lawyerSnapshot) {
            if (isProfileStreamLoading(lawyerSnapshot)) {
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: HomeColors.burgundy,
                ),
              );
            }

            final lawyerProfile = lawyerSnapshot.data;
            if (lawyerProfile == null) {
              return const Center(
                child: Text(
                  'Profil ma\'lumotlari topilmadi.',
                  style: TextStyle(color: HomeColors.mutedText),
                ),
              );
            }

            return StreamBuilder<int>(
              stream: _notificationRepository.watchUnreadCount(),
              builder: (context, unreadSnapshot) {
                final unreadCount = unreadSnapshot.data ?? 0;

                return StreamBuilder<UserProfile?>(
                  stream: _stream,
                  builder: (context, profileSnapshot) {
                    final profile = profileSnapshot.data;
                    final avatarUrl = lawyerProfile.avatarUrl.trim().isNotEmpty
                        ? lawyerProfile.avatarUrl
                        : (profile?.photoUrl ?? '');
                    final displayName = _displayName(profile, lawyerProfile);

                    return Column(
                      children: [
                        _ProfileTopBar(
                          topInset: topInset,
                          unreadNotificationCount: unreadCount,
                          onBack: widget.onBack,
                          onNotificationTap: _openNotifications,
                        ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                        children: [
                          _ProfileHeroSection(
                            displayName: displayName,
                            avatarUrl: avatarUrl,
                            ratingLabel: _ratingLabel(lawyerProfile),
                          ),
                          const SizedBox(height: 24),
                          _EditProfileButton(onTap: _openMyProfile),
                          const SizedBox(height: 20),
                          LawyerProfileMenuTile(
                            icon: Icons.description_outlined,
                            title: 'Hujjatlar',
                            onTap: _openMyProfile,
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.work_outline,
                            title: 'Xizmatlar va narxlar',
                            onTap: _openMyProfile,
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.location_on_outlined,
                            title: 'Faoliyat hududi',
                            onTap: _openMyProfile,
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.balance_outlined,
                            title: 'Mutaxassisliklar',
                            onTap: _openMyProfile,
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.settings_outlined,
                            title: 'Sozlamalar',
                            onTap: () => _showComingSoon('Sozlamalar'),
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.credit_card_outlined,
                            title: 'To\'lovlar',
                            onTap: () => _showComingSoon('To\'lovlar'),
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.notifications_none_outlined,
                            title: 'Bildirishnomalar',
                            onTap: _openNotifications,
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.help_outline,
                            title: 'Yordam',
                            onTap: () => _openPage(const HelpCenterPage()),
                          ),
                          const SizedBox(height: 12),
                          LawyerProfileMenuTile(
                            icon: Icons.logout_outlined,
                            title: 'Chiqish',
                            titleColor: const Color(0xFFD32F2F),
                            onTap: _logout,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ProfileTopBar extends StatelessWidget {
  const _ProfileTopBar({
    required this.topInset,
    this.unreadNotificationCount = 0,
    this.onBack,
    this.onNotificationTap,
  });

  final double topInset;
  final int unreadNotificationCount;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: LawyerProfileTabPage.headerBurgundy,
      padding: EdgeInsets.fromLTRB(4, topInset + 4, 8, 14),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const Expanded(
            child: Text(
              'Profil',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
          InkWell(
            onTap: onNotificationTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Positioned(
                      left: 0,
                      top: 2,
                      child: Icon(
                        Icons.notifications_none_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: unreadNotificationCount > 0
                          ? Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE53935),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                unreadNotificationCount > 99
                                    ? '99+'
                                    : '$unreadNotificationCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  height: 1,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileButton extends StatelessWidget {
  const _EditProfileButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.burgundy,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.edit_outlined, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text(
                'Profilni tahrirlash',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeroSection extends StatelessWidget {
  const _ProfileHeroSection({
    required this.displayName,
    required this.avatarUrl,
    required this.ratingLabel,
  });

  final String displayName;
  final String avatarUrl;
  final String ratingLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: HomeColors.gold,
              width: 2.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: avatarUrl.trim().isNotEmpty
              ? Image.network(
                  avatarUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _avatarFallback(),
                )
              : _avatarFallback(),
        ),
        const SizedBox(height: 18),
        Text(
          displayName,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
            height: 1.15,
            fontFamily: 'Georgia',
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Advokat',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: HomeColors.subtitleText,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.star_rounded,
              color: HomeColors.gold,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              ratingLabel,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: HomeColors.titleText,
                height: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _avatarFallback() {
    return ColoredBox(
      color: HomeColors.avatarBackground,
      child: Icon(
        Icons.person_outline,
        size: 48,
        color: HomeColors.burgundy.withValues(alpha: 0.55),
      ),
    );
  }
}
