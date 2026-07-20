import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_home_screen.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_rejected_screen.dart';

class PendingApprovalScreen extends StatelessWidget {
  PendingApprovalScreen({
    super.key,
    String? uid,
    FirestoreLawyerRepository? repository,
  })  : _uid = uid ?? FirebaseAuth.instance.currentUser?.uid,
        _repository = repository ?? FirestoreLawyerRepository();

  final String? _uid;
  final FirestoreLawyerRepository _repository;

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bosh sahifa — tez orada'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) {
      return const _PendingScaffold(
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
          return const _PendingScaffold(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: HomeColors.burgundy,
            ),
          );
        }

        if (snapshot.hasError) {
          return _PendingScaffold(
            child: Text(
              snapshot.error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
          );
        }

        final profile = snapshot.data;
        if (profile == null) {
          return const _PendingScaffold(
            child: Text(
              'Advokat profili yaratilmagan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: HomeColors.subtitleText, fontSize: 14),
            ),
          );
        }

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
          return const _PendingScaffold(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: HomeColors.burgundy,
            ),
          );
        }

        if (profile.isRejected) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => LawyerRejectedScreen(uid: uid),
              ),
            );
          });
          return const _PendingScaffold(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: HomeColors.burgundy,
            ),
          );
        }

        return _PendingScaffold(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _WaitingIllustration(),
              const SizedBox(height: 28),
              const Text(
                'Arizangiz yuborildi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HomeColors.burgundy,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Administrator tekshiruvdan so\'ng profilingiz faollashtiriladi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HomeColors.subtitleText,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () => _showComingSoon(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HomeColors.burgundy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppLayout.borderRadius),
                    ),
                  ),
                  child: const Text(
                    'Bosh sahifaga',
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

class _WaitingIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
      decoration: BoxDecoration(
        color: HomeColors.gold.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: HomeColors.burgundy.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
          ),
          const Icon(
            Icons.hourglass_top_rounded,
            color: HomeColors.gold,
            size: 56,
          ),
        ],
      ),
    );
  }
}

class _PendingScaffold extends StatelessWidget {
  const _PendingScaffold({required this.child});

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
