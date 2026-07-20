import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/navigation/app_exit.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';

class AdminLawyersPage extends StatefulWidget {
  const AdminLawyersPage({
    super.key,
    this.repository,
  });

  final FirestoreLawyerRepository? repository;

  @override
  State<AdminLawyersPage> createState() => _AdminLawyersPageState();
}

class _AdminLawyersPageState extends State<AdminLawyersPage> {
  late final FirestoreLawyerRepository _repository =
      widget.repository ?? FirestoreLawyerRepository();

  final Set<String> _updatingIds = {};

  Future<void> _updateStatus(String uid, String status) async {
    if (_updatingIds.contains(uid)) return;

    setState(() => _updatingIds.add(uid));

    try {
      await _repository.updateLawyerStatus(uid: uid, status: status);
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _updatingIds.remove(uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Admin Home is an application root: Android back must minimize the
    // app, never pop to a previous route and never re-navigate to Login.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) AppExit.minimizeApp();
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.burgundy,
        elevation: 0,
        title: const Text('Admin — Advokatlar'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: StreamBuilder<List<LawyerProfile>>(
          stream: _repository.watchPendingLawyers(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.burgundy,
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppLayout.horizontalPadding),
                  child: Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 14),
                  ),
                ),
              );
            }

            final lawyers = snapshot.data ?? const <LawyerProfile>[];
            if (lawyers.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppLayout.horizontalPadding),
                  child: Text(
                    'Kutilayotgan advokat arizalari yo\'q.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.subtitle,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.horizontalPadding,
                8,
                AppLayout.horizontalPadding,
                24,
              ),
              itemCount: lawyers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final lawyer = lawyers[index];
                final isUpdating = _updatingIds.contains(lawyer.id);

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppLayout.borderRadius),
                    border: Border.all(
                      color: AppColors.burgundy.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lawyer.fullName,
                        style: const TextStyle(
                          color: AppColors.burgundy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        lawyer.specializationsLabel,
                        style: const TextStyle(
                          color: AppColors.subtitle,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${lawyer.region}, ${lawyer.district}',
                        style: const TextStyle(
                          color: AppColors.subtitle,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tel: ${lawyer.phone} · Litsenziya: ${lawyer.licenseNumber}',
                        style: const TextStyle(
                          color: AppColors.subtitle,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isUpdating
                                  ? null
                                  : () => _updateStatus(
                                        lawyer.id,
                                        LawyerStatus.rejected,
                                      ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                              ),
                              child: isUpdating
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Rad etish'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isUpdating
                                  ? null
                                  : () => _updateStatus(
                                        lawyer.id,
                                        LawyerStatus.approved,
                                      ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.burgundy,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Tasdiqlash'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      ),
    );
  }
}
