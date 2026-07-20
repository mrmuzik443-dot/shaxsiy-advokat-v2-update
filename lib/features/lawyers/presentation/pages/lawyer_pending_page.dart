import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/pages/home_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';

class LawyerPendingPage extends StatelessWidget {
  LawyerPendingPage({
    super.key,
    String? uid,
    FirestoreLawyerRepository? repository,
  })  : _uid = uid ?? FirebaseAuth.instance.currentUser?.uid,
        _repository = repository ?? FirestoreLawyerRepository();

  final String? _uid;
  final FirestoreLawyerRepository _repository;

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) {
      return const _LawyerPendingScaffold(
        child: Text(
          'Advokat profili topilmadi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.subtitle, fontSize: 14),
        ),
      );
    }

    return StreamBuilder<LawyerProfile?>(
      stream: _repository.watchLawyerProfile(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LawyerPendingScaffold(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.burgundy,
            ),
          );
        }

        if (snapshot.hasError) {
          return _LawyerPendingScaffold(
            child: Text(
              snapshot.error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
          );
        }

        final profile = snapshot.data;
        if (profile == null) {
          return const _LawyerPendingScaffold(
            child: Text(
              'Advokat profili yaratilmagan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.subtitle, fontSize: 14),
            ),
          );
        }

        if (profile.isApproved) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const HomePage()),
              (_) => false,
            );
          });
          return const _LawyerPendingScaffold(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.burgundy,
            ),
          );
        }

        if (profile.isRejected) {
          return _LawyerPendingScaffold(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cancel_outlined,
                  color: Colors.red,
                  size: 56,
                ),
                const SizedBox(height: 16),
                Text(
                  profile.fullName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.burgundy,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Arizangiz rad etildi. Ma\'lumotlaringizni tekshirib, '
                  'qayta murojaat qiling.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.subtitle,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        }

        return _LawyerPendingScaffold(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                color: AppColors.gold,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                profile.fullName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.burgundy,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Arizangiz ko\'rib chiqilmoqda.\n'
                'Admin tasdiqlagach, profilingiz avtomatik faollashadi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.subtitle,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Holat: ${LawyerStatus.pending}',
                style: TextStyle(
                  color: AppColors.burgundy.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LawyerPendingScaffold extends StatelessWidget {
  const _LawyerPendingScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
