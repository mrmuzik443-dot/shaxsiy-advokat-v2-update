import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/login_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_home_screen.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/pending_approval_screen.dart';

class LawyerRejectedScreen extends StatelessWidget {
  LawyerRejectedScreen({
    super.key,
    String? uid,
    FirestoreLawyerRepository? repository,
  })  : _uid = uid ?? FirebaseAuth.instance.currentUser?.uid,
        _repository = repository ?? FirestoreLawyerRepository();

  final String? _uid;
  final FirestoreLawyerRepository _repository;

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature — tez orada'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) {
      return const _RejectedScaffold(
        child: Text(
          'Advokat profili topilmadi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: HomeColors.subtitleText, fontSize: 14),
        ),
      );
    }

    return StreamBuilder<LawyerProfile?>(
      stream: _repository.watchLawyerProfile(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _RejectedScaffold(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: HomeColors.burgundy,
            ),
          );
        }

        final profile = snapshot.data;
        if (profile != null) {
          if (profile.isApproved) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (_) => const LawyerHomeScreen(),
                ),
                (_) => false,
              );
            });
            return const _RejectedScaffold(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomeColors.burgundy,
              ),
            );
          }

          if (profile.isPending) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => PendingApprovalScreen(uid: uid),
                ),
              );
            });
            return const _RejectedScaffold(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomeColors.burgundy,
              ),
            );
          }
        }

        return _RejectedScaffold(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cancel_outlined,
                  color: Colors.red,
                  size: 56,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Arizangiz rad etildi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HomeColors.burgundy,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                profile?.fullName.isNotEmpty == true
                    ? '${profile!.fullName}, arizangiz administrator tomonidan rad etildi.'
                    : 'Arizangiz administrator tomonidan rad etildi.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HomeColors.subtitleText,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Qo\'shimcha ma\'lumot uchun qo\'llab-quvvatlash xizmatiga murojaat qiling.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HomeColors.subtitleText,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () => _showComingSoon(context, 'Qo\'llab-quvvatlash'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HomeColors.burgundy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppLayout.borderRadius),
                    ),
                  ),
                  child: const Text(
                    'Qo\'llab-quvvatlash',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginPage(),
                      ),
                      (_) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HomeColors.burgundy,
                    side: const BorderSide(color: HomeColors.burgundy),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppLayout.borderRadius),
                    ),
                  ),
                  child: const Text(
                    'Chiqish',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RejectedScaffold extends StatelessWidget {
  const _RejectedScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: AppLayout.maxContentWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.horizontalPadding,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
