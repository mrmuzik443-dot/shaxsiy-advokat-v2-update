import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/pages/home_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/about_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/help_center_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/language_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/notifications_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/personal_info_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/privacy_policy_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/pages/security_page.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/providers/profile_providers.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_completeness_calculator.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/widgets/logout_dialog.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/widgets/profile_completeness_card.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/widgets/profile_header_card.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/widgets/profile_menu_tile.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  Stream<UserProfile?>? _profileStream;

  Stream<UserProfile?> get _stream =>
      _profileStream ??= ref.read(profileRepositoryProvider).watchCurrentUserProfile();

  Future<void> _logout() async {
    final confirmed = await showLogoutDialog(context);
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(profileRepositoryProvider).signOut();
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const HomePage(guestMode: true),
        ),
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

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomeColors.background,
      child: StreamBuilder<UserProfile?>(
        stream: _stream,
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomeColors.burgundy,
              ),
            );
          }

          final profile = snapshot.data;
          if (profile == null) {
            return const Center(
              child: Text(
                'Profil ma\'lumotlari topilmadi.',
                style: TextStyle(color: HomeColors.mutedText),
              ),
            );
          }

          final completeness =
              ProfileCompletenessCalculator.calculate(profile);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              ProfileHeaderCard(profile: profile),
              const SizedBox(height: 12),
              ProfileCompletenessCard(percentage: completeness),
              const SizedBox(height: 20),
              ProfileMenuTile(
                icon: Icons.person_outline_rounded,
                title: 'Shaxsiy ma\'lumotlar',
                onTap: () => _openPage(const PersonalInfoPage()),
              ),
              const SizedBox(height: 10),
              ProfileMenuTile(
                icon: Icons.language_rounded,
                title: 'Ilova tili',
                subtitle: ProfileFormatters.languageLabel(profile.language),
                onTap: () => _openPage(const LanguagePage()),
              ),
              const SizedBox(height: 10),
              ProfileMenuTile(
                icon: Icons.lock_outline_rounded,
                title: 'Xavfsizlik va Parol',
                onTap: () => _openPage(const SecurityPage()),
              ),
              const SizedBox(height: 10),
              ProfileMenuTile(
                icon: Icons.notifications_none_rounded,
                title: 'Bildirishnomalar',
                onTap: () => _openPage(const NotificationsPage()),
              ),
              const SizedBox(height: 10),
              ProfileMenuTile(
                icon: Icons.help_outline,
                title: 'Yordam markazi',
                onTap: () => _openPage(const HelpCenterPage()),
              ),
              const SizedBox(height: 10),
              ProfileMenuTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Maxfiylik siyosati',
                onTap: () => _openPage(const PrivacyPolicyPage()),
              ),
              const SizedBox(height: 10),
              ProfileMenuTile(
                icon: Icons.info_outline_rounded,
                title: 'Ilova haqida',
                onTap: () => _openPage(const AboutPage()),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _logout,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Hisobdan chiqish',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
