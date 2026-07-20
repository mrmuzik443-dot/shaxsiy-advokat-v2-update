import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/providers/profile_providers.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class SecurityPage extends ConsumerWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.read(profileRepositoryProvider);
    final isPhoneAuth = repository.isPhoneAuthentication;

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: const Text(
          'Xavfsizlik va Parol',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: StreamBuilder<UserProfile?>(
        stream: repository.watchCurrentUserProfile(),
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }

          final profile = snapshot.data;
          final phone = profile?.phone ?? '';
          final lastLogin = profile?.lastLogin;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _InfoCard(
                title: 'Telefon raqami',
                value: ProfileFormatters.formatPhone(phone),
                icon: Icons.phone_android_rounded,
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Oxirgi kirish',
                value: lastLogin == null
                    ? 'Ma\'lumot yo\'q'
                    : DateFormat('dd.MM.yyyy HH:mm').format(lastLogin),
                icon: Icons.schedule_rounded,
              ),
              if (!isPhoneAuth) ...[
                const SizedBox(height: 12),
                _InfoCard(
                  title: 'Parol',
                  value: 'Parol orqali kirish faol',
                  icon: Icons.lock_outline_rounded,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: HomeColors.burgundy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: HomeColors.burgundy, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HomeColors.mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.titleText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
