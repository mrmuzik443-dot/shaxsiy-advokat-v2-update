import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/models/phone_verification_session.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/models/user_document.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_registration_data.dart';

class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirestoreUserRepository? userRepository,
    FirestoreLawyerRepository? lawyerRepository,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _userRepository = userRepository ?? FirestoreUserRepository(),
        _lawyerRepository = lawyerRepository ?? FirestoreLawyerRepository();

  final FirebaseAuth _auth;
  final FirestoreUserRepository _userRepository;
  final FirestoreLawyerRepository _lawyerRepository;

  // TODO(security-password): Inject PasswordAuthService here when enabling
  // Phone + Password login. Do NOT remove Phone Auth / OTP methods below.

  bool get isAuthenticated => _auth.currentUser != null;

  Future<UserDocument?> findUserByPhone(String phone) async {
    final client = await _userRepository.findByPhone(phone);
    if (client != null) {
      return client;
    }

    final lawyer = await _lawyerRepository.findByPhone(phone);
    if (lawyer == null) {
      return null;
    }

    return UserDocument(
      id: lawyer.id,
      firstName: lawyer.firstName,
      lastName: lawyer.lastName,
      phone: lawyer.phone,
      role: UserRoles.lawyer,
    );
  }

  Future<UserDocument?> getCurrentUserDocument() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    final lawyer = await _lawyerRepository.getLawyerProfile(uid);
    if (lawyer != null) {
      return UserDocument(
        id: lawyer.id,
        firstName: lawyer.firstName,
        lastName: lawyer.lastName,
        phone: lawyer.phone,
        role: UserRoles.lawyer,
      );
    }

    return _userRepository.getCurrentUserDocument();
  }

  Future<void> createLawyerProfile(LawyerRegistrationData data) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const AuthException(
        'Advokat profilini yaratish uchun avval tizimga kiring.',
      );
    }

    await _lawyerRepository.createLawyer(uid: uid, data: data);
  }

  Future<void> createMinimalLawyerProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const AuthException(
        'Advokat profilini yaratish uchun avval tizimga kiring.',
      );
    }

    await _lawyerRepository.createMinimalLawyer(
      uid: uid,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
    );
  }

  Future<String> registerClient({
    required String firstName,
    required String lastName,
    required String phone,
  }) {
    return _userRepository.createOrUpdateClient(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
    );
  }

  Future<PhoneVerificationSession> startPhoneVerification(String phone) {
    return _requestPhoneVerification(phone);
  }

  Future<PhoneVerificationSession> resendPhoneVerification(
    String phone, {
    int? forceResendingToken,
  }) {
    return _requestPhoneVerification(
      phone,
      forceResendingToken: forceResendingToken,
    );
  }

  Future<void> verifyOtpAndCompleteLogin({
    required String phone,
    required String otp,
    required PhoneVerificationSession session,
    String? userDocumentId,
    String? role,
  }) async {
    AuthFlowLogger.logCurrentUser('verifyOtp.before');
    AuthFlowLogger.log(
      'verifyOtpAndCompleteLogin phone=${PhoneFormatter.normalize(phone)} '
      'session.autoVerified=${session.autoVerified} role=$role',
    );

    if (session.autoVerified &&
        _auth.currentUser != null &&
        otp.trim().isEmpty) {
      AuthFlowLogger.logDecision(
        'verifyOtp.credentialSignIn',
        allowed: false,
        reason: 'autoVerified session with existing currentUser and empty OTP — skipping credential',
      );
      AuthFlowLogger.log('autoVerified user already signed in -> updateLastLogin');
      AuthFlowLogger.log(
        'signInWithCredential success uid=${_auth.currentUser?.uid}',
      );
      await _updateLastLoginAfterAuth(
        phone: phone,
        role: role,
        userDocumentId: userDocumentId,
      );
      AuthFlowLogger.logCurrentUser('verifyOtp.after');
      return;
    }

    final confirmationResult = session.confirmationResult;
    if (confirmationResult != null) {
      AuthFlowLogger.log('web -> confirmationResult.confirm()');
      try {
        await confirmationResult.confirm(otp.trim());
        AuthFlowLogger.log(
          'signInWithCredential success uid=${_auth.currentUser?.uid}',
        );
      } on FirebaseAuthException catch (error, stackTrace) {
        AuthFlowLogger.logException(error, stackTrace);
        AuthFlowLogger.log('confirmationResult.confirm failed code=${error.code}');
        throw AuthException.fromFirebaseAuth(error);
      }
    } else {
      AuthFlowLogger.log('OTP -> signInWithCredential(PhoneAuthCredential)');
      await _signInWithSmsCode(
        smsCode: otp,
        verificationId: session.verificationId,
      );
    }

    AuthFlowLogger.log('OTP success -> updateLastLogin');
    await _updateLastLoginAfterAuth(
      phone: phone,
      role: role,
      userDocumentId: userDocumentId,
    );
    AuthFlowLogger.logCurrentUser('verifyOtp.after');
  }

  Future<void> _updateLastLoginAfterAuth({
    required String phone,
    String? role,
    String? userDocumentId,
  }) async {
    AuthFlowLogger.logStep(1, 'updateLastLogin started');
    AuthFlowLogger.log(
      'updateLastLogin role=$role userDocumentId=$userDocumentId',
    );

    if (role == UserRoles.lawyer) {
      AuthFlowLogger.log('updateLastLogin -> lawyer branch (findByPhone gate)');
      final existingLawyer = await _lawyerRepository.findByPhone(phone);
      AuthFlowLogger.log(
        'updateLastLogin lawyer exists=${existingLawyer != null}',
      );
      if (existingLawyer != null) {
        await _lawyerRepository.updateLastLogin(phone: phone);
      } else {
        AuthFlowLogger.logDecision(
          'updateLastLogin.lawyer',
          allowed: false,
          reason: 'findByPhone returned null — update skipped',
        );
      }
      AuthFlowLogger.logStep(2, 'updateLastLogin completed');
      return;
    }

    AuthFlowLogger.log('updateLastLogin -> client branch');
    await _userRepository.updateLastLogin(
      phone: phone,
      userDocumentId: userDocumentId,
    );
    AuthFlowLogger.logStep(2, 'updateLastLogin completed');
  }

  Future<PhoneVerificationSession> _requestPhoneVerification(
    String phone, {
    int? forceResendingToken,
  }) async {
    final normalizedPhone = PhoneFormatter.normalize(phone);
    final phoneNumber = PhoneFormatter.toE164(phone);

    AuthFlowLogger.log(
      'startPhoneVerification normalizedPhone=$normalizedPhone '
      'e164=$phoneNumber resend=${forceResendingToken != null}',
    );

    if (kIsWeb) {
      AuthFlowLogger.log('platform=web -> signInWithPhoneNumber()');
      return _startWebPhoneVerification(phoneNumber);
    }

    AuthFlowLogger.log('platform=mobile -> verifyPhoneNumber()');
    return _startMobilePhoneVerification(
      phoneNumber,
      forceResendingToken: forceResendingToken,
    );
  }

  Future<PhoneVerificationSession> _startWebPhoneVerification(
    String phoneNumber,
  ) async {
    try {
      AuthFlowLogger.log('calling signInWithPhoneNumber($phoneNumber)');
      final confirmationResult = await _auth.signInWithPhoneNumber(phoneNumber);
      AuthFlowLogger.log(
        'signInWithPhoneNumber success verificationId=${confirmationResult.verificationId} '
        'confirmationResultReady=true',
      );

      return PhoneVerificationSession(
        verificationId: confirmationResult.verificationId,
        confirmationResult: confirmationResult,
      );
    } on FirebaseAuthException catch (error) {
      AuthFlowLogger.log('signInWithPhoneNumber failed code=${error.code}');
      throw AuthException.fromFirebaseAuth(error);
    } catch (error) {
      throw AuthException(
        'SMS kodini yuborishda xatolik yuz berdi.',
        cause: error,
      );
    }
  }

  Future<PhoneVerificationSession> _startMobilePhoneVerification(
    String phoneNumber, {
    int? forceResendingToken,
  }) async {
    final completer = Completer<PhoneVerificationSession>();

    try {
      AuthFlowLogger.log('calling verifyPhoneNumber($phoneNumber)');
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: forceResendingToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          if (_auth.currentUser != null) {
            AuthFlowLogger.log(
              'verificationCompleted ignored — existing session, waiting for codeSent',
            );
            return;
          }
          AuthFlowLogger.log(
            'verifyPhoneNumber verificationCompleted -> signInWithCredential',
          );
          try {
            await _auth.signInWithCredential(credential);
            AuthFlowLogger.log(
              'signInWithCredential success uid=${_auth.currentUser?.uid}',
            );
            if (!completer.isCompleted) {
              completer.complete(
                const PhoneVerificationSession(
                  verificationId: '',
                  autoVerified: true,
                ),
              );
            }
          } catch (error, stackTrace) {
            AuthFlowLogger.logException(error, stackTrace);
            if (!completer.isCompleted) {
              completer.completeError(
                error is FirebaseAuthException
                    ? AuthException.fromFirebaseAuth(error)
                    : AuthException(
                        'Tasdiqlashda xatolik yuz berdi.',
                        cause: error,
                      ),
              );
            }
          }
        },
        verificationFailed: (FirebaseAuthException error) {
          AuthFlowLogger.log(
            'verifyPhoneNumber verificationFailed code=${error.code}',
          );
          if (!completer.isCompleted) {
            completer.completeError(AuthException.fromFirebaseAuth(error));
          }
        },
        codeSent: (verificationId, resendToken) {
          AuthFlowLogger.log(
            'verifyPhoneNumber codeSent verificationId=$verificationId',
          );
          if (!completer.isCompleted) {
            completer.complete(
              PhoneVerificationSession(
                verificationId: verificationId,
                forceResendingToken: resendToken,
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (verificationId) {
          AuthFlowLogger.log(
            'verifyPhoneNumber codeAutoRetrievalTimeout verificationId=$verificationId',
          );
          if (!completer.isCompleted) {
            completer.complete(
              PhoneVerificationSession(
                verificationId: verificationId,
                forceResendingToken: forceResendingToken,
              ),
            );
          }
        },
      );
    } catch (error) {
      if (!completer.isCompleted) {
        completer.completeError(
          error is FirebaseAuthException
              ? AuthException.fromFirebaseAuth(error)
              : AuthException(
                  'SMS kodini yuborishda xatolik yuz berdi.',
                  cause: error,
                ),
        );
      }
    }

    return completer.future;
  }

  Future<void> _signInWithSmsCode({
    required String smsCode,
    required String verificationId,
  }) async {
    try {
      AuthFlowLogger.log(
        'signInWithCredential via PhoneAuthProvider.credential '
        'verificationId=$verificationId',
      );
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode.trim(),
      );

      await _auth.signInWithCredential(credential);
      AuthFlowLogger.log('signInWithCredential success uid=${_auth.currentUser?.uid}');
    } on FirebaseAuthException catch (error, stackTrace) {
      AuthFlowLogger.logException(error, stackTrace);
      AuthFlowLogger.log('signInWithCredential failed code=${error.code}');
      throw AuthException.fromFirebaseAuth(error);
    } catch (error, stackTrace) {
      AuthFlowLogger.logException(error, stackTrace);
      throw AuthException(
        'Tasdiqlashda xatolik yuz berdi.',
        cause: error,
      );
    }
  }
}
