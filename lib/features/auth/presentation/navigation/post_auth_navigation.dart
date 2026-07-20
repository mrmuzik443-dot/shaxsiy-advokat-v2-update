import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/features/admin/presentation/pages/admin_lawyers_page.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/services/force_update_service.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/models/user_document.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_gate.dart';
import 'package:shaxsiy_advokat_v2/features/home/presentation/pages/home_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_home_screen.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_rejected_screen.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/repositories/firestore_notification_repository.dart';

class PostAuthNavigation {
  PostAuthNavigation({
    FirebaseAuth? auth,
    FirestoreUserRepository? userRepository,
    FirestoreLawyerRepository? lawyerRepository,
    ForceUpdateService? forceUpdateService,
    FirestoreNotificationRepository? notificationRepository,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _userRepository = userRepository ?? FirestoreUserRepository(),
        _lawyerRepository = lawyerRepository ?? FirestoreLawyerRepository(),
        _forceUpdateService = forceUpdateService ?? ForceUpdateService(),
        _notificationRepository =
            notificationRepository ?? FirestoreNotificationRepository();

  final FirebaseAuth _auth;
  final FirestoreUserRepository _userRepository;
  final FirestoreLawyerRepository _lawyerRepository;
  final ForceUpdateService _forceUpdateService;
  final FirestoreNotificationRepository _notificationRepository;

  Future<void> navigate(
    BuildContext context, {
    UserDocument? user,
    bool skipForceUpdate = false,
  }) async {
    AuthFlowLogger.log('postAuthNavigation.navigate started');
    AuthFlowLogger.logCurrentUser('postAuth.before');
    try {
      final resolvedUser = user ?? await _userRepository.getCurrentUserDocument();
      final role = resolvedUser?.role ?? UserRoles.client;
      final uid = _auth.currentUser?.uid;

      if (!skipForceUpdate) {
        final phone = _auth.currentUser?.phoneNumber?.trim().isNotEmpty == true
            ? _auth.currentUser!.phoneNumber
            : resolvedUser?.phone;
        final updateDecision = await _forceUpdateService.evaluate(
          authenticatedPhone: phone,
        );
        if (!context.mounted) return;
        final updateConfig = updateDecision.config;
        if (updateConfig != null) {
          await _notificationRepository.syncAppUpdateNotification(
            shouldNotify: updateDecision.mustUpdate,
            latestVersion: updateConfig.latestVersion,
            downloadUrl: updateConfig.downloadUrl,
            role: resolvedUser?.role ?? '',
          );
          if (!context.mounted) return;
        }
      }

      AuthFlowLogger.log(
        'postAuth resolvedUser=${resolvedUser?.id} role=$role uid=$uid',
      );

      if (!context.mounted) {
        AuthFlowLogger.logDecision(
          'postAuth.navigate',
          allowed: false,
          reason: 'context not mounted before destination selection',
        );
        return;
      }

      final Widget destination;
      switch (role) {
        case UserRoles.admin:
          destination = const AdminLawyersPage();
          AuthFlowLogger.log('postAuth role branch -> AdminLawyersPage');
        case UserRoles.lawyer:
          AuthFlowLogger.log('postAuth role branch -> lawyer');
          if (uid == null) {
            destination = const LawyerHomeScreen();
            AuthFlowLogger.log('postAuth lawyer uid=null -> LawyerHomeScreen');
          } else {
            final profile = await _lawyerRepository.getLawyerProfile(uid);
            AuthFlowLogger.log(
              'postAuth lawyer profile exists=${profile != null} '
              'status=${profile?.status} profileCompletion=${profile?.profileCompletion}',
            );
            if (!context.mounted) {
              AuthFlowLogger.logDecision(
                'postAuth.navigate',
                allowed: false,
                reason: 'context not mounted after getLawyerProfile',
              );
              return;
            }
            if (profile != null && profile.isRejected) {
              destination = LawyerRejectedScreen(uid: uid);
              AuthFlowLogger.log('postAuth lawyer rejected -> LawyerRejectedScreen');
            } else {
              destination = const LawyerHomeScreen();
              AuthFlowLogger.log('postAuth lawyer -> LawyerHomeScreen');
            }
          }
        default:
          final guestIntent = GuestAuthGate.takePending();
          destination = HomePage(
            initialTab: GuestAuthGate.initialTabFor(guestIntent?.action),
            postAuthAction: guestIntent?.action,
            postAuthLawyerId: guestIntent?.lawyerId,
            postAuthLawyerName: guestIntent?.lawyerName,
            postAuthLawyerPhotoUrl: guestIntent?.lawyerPhotoUrl,
          );
          AuthFlowLogger.log(
            'postAuth role branch -> HomePage (client) '
            'guestResume=${guestIntent?.action}',
          );
      }

      if (!context.mounted) {
        AuthFlowLogger.logDecision(
          'postAuth.navigate',
          allowed: false,
          reason: 'context not mounted before Navigator.push',
        );
        return;
      }

      AuthFlowLogger.logStep(9, 'destination screen: ${destination.runtimeType}');
      AuthFlowLogger.logStep(10, 'before Navigator.push');
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => destination),
        (_) => false,
      );
      AuthFlowLogger.logStep(11, 'after Navigator.push');
    } catch (error, stackTrace) {
      AuthFlowLogger.logException(error, stackTrace);
      rethrow;
    }
  }
}
