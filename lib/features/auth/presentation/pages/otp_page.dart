import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/core/widgets/app_logo.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/models/phone_verification_session.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/navigation/post_auth_navigation.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_home_screen.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/reset_password_page.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/widgets/otp_pin_input.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';

class OtpPage extends StatefulWidget {
  const OtpPage({
    super.key,
    required this.phoneNumber,
    this.firstName,
    this.lastName,
    this.role,
    this.userDocumentId,
    this.isRegistration = false,
    this.isPasswordReset = false,
  });

  final String phoneNumber;
  final String? firstName;
  final String? lastName;
  final String? role;
  final String? userDocumentId;
  final bool isRegistration;

  /// When true, after OTP success open [ResetPasswordPage] instead of home.
  /// Default false — existing login/registration OTP flow is unchanged.
  final bool isPasswordReset;

  static const int countdownSeconds = 60;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _authRepository = AuthRepository();
  final _postAuthNavigation = PostAuthNavigation();

  final _otpInputKey = GlobalKey<OtpPinInputState>();
  final _resendKey = GlobalKey<_OtpResendSectionState>();
  final _errorMessage = ValueNotifier<String?>(null);

  bool _isVerifying = false;
  bool _isSendingCode = false;
  PhoneVerificationSession? _verificationSession;

  @override
  void initState() {
    super.initState();
    AuthFlowLogger.logCurrentUser('otp.initState');
    AuthFlowLogger.log(
      'otp.opened phone=${widget.phoneNumber} role=${widget.role} '
      'isRegistration=${widget.isRegistration} '
      'isPasswordReset=${widget.isPasswordReset}',
    );
    unawaited(_sendVerificationCode());
  }

  @override
  void dispose() {
    _errorMessage.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    _errorMessage.value = formatAuthError(error);
  }

  Future<void> _sendVerificationCode({int? forceResendingToken}) async {
    if (_isSendingCode) {
      AuthFlowLogger.logDecision(
        'otp.sendVerificationCode',
        allowed: false,
        reason: '_isSendingCode=true',
      );
      return;
    }

    AuthFlowLogger.logCurrentUser('otp.beforeSendCode');
    setState(() {
      _isSendingCode = true;
    });
    if (forceResendingToken == null) {
      _errorMessage.value = null;
    }

    try {
      final session = forceResendingToken == null
          ? await _authRepository.startPhoneVerification(widget.phoneNumber)
          : await _authRepository.resendPhoneVerification(
              widget.phoneNumber,
              forceResendingToken: forceResendingToken,
            );

      if (!mounted) {
        AuthFlowLogger.logDecision(
          'otp.afterSendCode',
          allowed: false,
          reason: 'OtpPage not mounted',
        );
        return;
      }

      setState(() {
        _verificationSession = session;
        _isSendingCode = false;
      });

      AuthFlowLogger.log(
        'otp.session received autoVerified=${session.autoVerified} '
        'verificationId=${session.verificationId.isEmpty ? 'empty' : 'set'} '
        '_isSendingCode=false',
      );
      AuthFlowLogger.logCurrentUser('otp.afterSendCode');

      if (session.autoVerified) {
        AuthFlowLogger.log('otp -> autoVerified session, calling _completeLoginAfterVerification');
        await _completeLoginAfterVerification(session);
      }
    } on AuthException catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
    } on FirebaseAuthException catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
    } catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
    } finally {
      if (mounted) {
        setState(() {
          _isSendingCode = false;
        });
      }
    }
  }

  void _onOtpChanged(String _) {
    if (_errorMessage.value != null) {
      _errorMessage.value = null;
    }
  }

  Future<void> _logPostOtpFirestoreState({
    required String destinationScreen,
    String? role,
  }) async {
    try {
      AuthFlowLogger.logStep(3, 'reading Firestore user document');
      final uid = FirebaseAuth.instance.currentUser?.uid;
      AuthFlowLogger.logStep(4, 'user uid: ${uid ?? 'null'}');

      final user = await _authRepository.getCurrentUserDocument();
      AuthFlowLogger.logStep(5, 'role: ${role ?? user?.role ?? 'null'}');

      if (uid != null) {
        final lawyerProfile =
            await FirestoreLawyerRepository().getLawyerProfile(uid);
        if (lawyerProfile != null) {
          AuthFlowLogger.logStep(6, 'status: ${lawyerProfile.status}');
          AuthFlowLogger.logStep(
            7,
            'profileCompletion: ${lawyerProfile.profileCompletion}',
          );
        } else {
          AuthFlowLogger.logStep(
            6,
            'status: ${user?.status ?? 'null'}',
          );
          AuthFlowLogger.logStep(7, 'profileCompletion: n/a');
        }
        AuthFlowLogger.logStep(
          8,
          'lawyer document exists: ${lawyerProfile != null}',
        );
      } else {
        AuthFlowLogger.logStep(6, 'status: ${user?.status ?? 'null'}');
        AuthFlowLogger.logStep(7, 'profileCompletion: n/a');
        AuthFlowLogger.logStep(8, 'lawyer document exists: false');
      }

      if (destinationScreen.isNotEmpty) {
        AuthFlowLogger.logStep(9, 'destination screen: $destinationScreen');
      }
    } catch (error, stackTrace) {
      AuthFlowLogger.logException(error, stackTrace);
    }
  }

  Future<void> _finishLogin() async {
    AuthFlowLogger.log('_finishLogin started mounted=$mounted');
    AuthFlowLogger.logCurrentUser('otp.finishLogin.start');

    if (widget.isPasswordReset) {
      await _finishPasswordReset();
      return;
    }

    final isLawyerRegistration =
        widget.isRegistration && widget.role == UserRoles.lawyer;

    AuthFlowLogger.logDecision(
      'otp.finishLogin.lawyerRegistration',
      allowed: isLawyerRegistration,
      reason: 'isRegistration=${widget.isRegistration} role=${widget.role}',
    );

    if (isLawyerRegistration) {
      await _authRepository.createMinimalLawyerProfile(
        firstName: widget.firstName ?? '',
        lastName: widget.lastName ?? '',
        phone: widget.phoneNumber,
      );

      if (!mounted) {
        AuthFlowLogger.logDecision(
          'otp.finishLogin.lawyerRegistration.navigate',
          allowed: false,
          reason: 'OtpPage not mounted after createMinimalLawyerProfile',
        );
        return;
      }

      await _logPostOtpFirestoreState(
        destinationScreen: 'LawyerHomeScreen',
        role: UserRoles.lawyer,
      );

      if (!mounted) {
        AuthFlowLogger.logDecision(
          'otp.finishLogin.lawyerRegistration.navigate',
          allowed: false,
          reason: 'OtpPage not mounted after post-OTP Firestore logging',
        );
        return;
      }

      AuthFlowLogger.logStep(10, 'before Navigator.push');
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const LawyerHomeScreen(),
        ),
        (_) => false,
      );
      AuthFlowLogger.logStep(11, 'after Navigator.push');
      return;
    }

    if (!mounted) {
      AuthFlowLogger.logDecision(
        'otp.finishLogin.navigate',
        allowed: false,
        reason: 'OtpPage not mounted before post-auth reads',
      );
      return;
    }

    await _logPostOtpFirestoreState(
      destinationScreen: '',
      role: widget.role,
    );

    final user = await _authRepository.getCurrentUserDocument();
    if (!mounted) {
      AuthFlowLogger.logDecision(
        'otp.finishLogin.navigate',
        allowed: false,
        reason: 'OtpPage not mounted after getCurrentUserDocument',
      );
      return;
    }

    await _postAuthNavigation.navigate(
      context,
      user: user,
    );
  }

  /// Password-reset branch only. Does not affect login/registration OTP.
  Future<void> _finishPasswordReset() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final userId = uid ?? widget.userDocumentId;
    if (userId == null || userId.isEmpty) {
      _showError(
        const AuthException(
          'Foydalanuvchi aniqlanmadi. Qayta urinib ko\'ring.',
        ),
      );
      return;
    }

    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResetPasswordPage(
          userId: userId,
          phone: widget.phoneNumber,
        ),
      ),
    );
  }

  Future<void> _onOtpCompleted(String code) async {
    AuthFlowLogger.logCurrentUser('otp.beforeManualVerify');
    if (_isVerifying) {
      AuthFlowLogger.logDecision(
        'otp.onOtpCompleted',
        allowed: false,
        reason: '_isVerifying=true',
      );
      return;
    }

    final session = _verificationSession;
    if (session == null) {
      AuthFlowLogger.logDecision(
        'otp.onOtpCompleted',
        allowed: false,
        reason: 'verification session is null',
      );
      _errorMessage.value = 'SMS kodi hali yuborilmagan. Biroz kuting.';
      return;
    }

    AuthFlowLogger.log(
      'otp.onOtpCompleted session.autoVerified=${session.autoVerified}',
    );

    setState(() {
      _isVerifying = true;
    });
    _errorMessage.value = null;

    try {
      await _authRepository.verifyOtpAndCompleteLogin(
        phone: widget.phoneNumber,
        otp: code,
        session: session,
        userDocumentId: widget.userDocumentId,
        role: widget.role,
      );

      AuthFlowLogger.logCurrentUser('otp.afterManualVerify');
      if (!mounted) {
        AuthFlowLogger.logDecision(
          'otp.onOtpCompleted.finishLogin',
          allowed: false,
          reason: 'OtpPage not mounted after verifyOtpAndCompleteLogin',
        );
        return;
      }
      await _finishLogin();
    } on AuthException catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
      _otpInputKey.currentState?.clear();
    } on FirebaseAuthException catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
      _otpInputKey.currentState?.clear();
    } catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
      _otpInputKey.currentState?.clear();
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _completeLoginAfterVerification(
    PhoneVerificationSession session,
  ) async {
    AuthFlowLogger.logCurrentUser('otp.beforeAutoVerify');
    if (_isVerifying) {
      AuthFlowLogger.logDecision(
        'otp.completeLoginAfterVerification',
        allowed: false,
        reason: '_isVerifying=true',
      );
      return;
    }

    setState(() {
      _isVerifying = true;
    });
    _errorMessage.value = null;

    try {
      AuthFlowLogger.log(
        'otp.autoVerify session.autoVerified=${session.autoVerified} '
        'role=${widget.role}',
      );
      await _authRepository.verifyOtpAndCompleteLogin(
        phone: widget.phoneNumber,
        otp: '',
        session: session,
        userDocumentId: widget.userDocumentId,
        role: widget.role,
      );

      AuthFlowLogger.logCurrentUser('otp.afterAutoVerify');
      if (!mounted) {
        AuthFlowLogger.logDecision(
          'otp.completeLoginAfterVerification.finishLogin',
          allowed: false,
          reason: 'OtpPage not mounted after verifyOtpAndCompleteLogin',
        );
        return;
      }
      await _finishLogin();
    } on AuthException catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
    } on FirebaseAuthException catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
    } catch (error, stackTrace) {
      if (!mounted) return;
      AuthFlowLogger.logException(error, stackTrace);
      _showError(error);
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _onResendTap() async {
    if (_isVerifying || _isSendingCode) return;

    _otpInputKey.currentState?.clear();
    _resendKey.currentState?.restartCountdown();

    await _sendVerificationCode(
      forceResendingToken: _verificationSession?.forceResendingToken,
    );
  }

  String get _formattedPhone =>
      PhoneFormatter.toInternational(widget.phoneNumber);

  @override
  Widget build(BuildContext context) {
    final isBusy = _isVerifying || _isSendingCode;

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
              child: Center(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: isBusy ? null : () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: AppColors.burgundy,
                            size: 20,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Center(child: AppLogo()),
                      const SizedBox(height: 20),
                      _buildTitle(),
                      const SizedBox(height: 8),
                      _buildSubtitle(),
                      const SizedBox(height: 20),
                      _buildPhoneSection(),
                      const SizedBox(height: 24),
                      OtpPinInput(
                        key: _otpInputKey,
                        enabled: !_isVerifying,
                        onCompleted: _onOtpCompleted,
                        onChanged: _onOtpChanged,
                      ),
                      if (isBusy) ...[
                        const SizedBox(height: 16),
                        const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.burgundy,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      ValueListenableBuilder<String?>(
                        valueListenable: _errorMessage,
                        builder: (context, message, _) {
                          if (message == null) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      _OtpResendSection(
                        key: _resendKey,
                        countdownSeconds: OtpPage.countdownSeconds,
                        isBusy: isBusy,
                        onResend: _onResendTap,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      widget.isPasswordReset ? 'Parolni tiklash' : 'Tasdiqlash kodi',
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: AppColors.burgundy,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        height: 1.3,
      ),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      widget.isPasswordReset
          ? 'Parolni yangilash uchun SMS orqali yuborilgan 6 xonali kodni kiriting.'
          : 'SMS orqali yuborilgan 6 xonali kodni kiriting.',
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: AppColors.subtitle,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
    );
  }

  Widget _buildPhoneSection() {
    return Column(
      children: [
        const Text(
          'Telefon',
          style: TextStyle(
            color: AppColors.subtitle,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _formattedPhone,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.burgundy,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }

}

class _OtpResendSection extends StatefulWidget {
  const _OtpResendSection({
    super.key,
    required this.countdownSeconds,
    required this.isBusy,
    required this.onResend,
  });

  final int countdownSeconds;
  final bool isBusy;
  final VoidCallback onResend;

  @override
  State<_OtpResendSection> createState() => _OtpResendSectionState();
}

class _OtpResendSectionState extends State<_OtpResendSection> {
  Timer? _timer;
  late int _secondsRemaining;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    restartCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void restartCountdown() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = widget.countdownSeconds;
      _canResend = false;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
          _canResend = true;
        });
        return;
      }

      setState(() {
        _secondsRemaining--;
      });
    });
  }

  String get _countdownLabel {
    final minutes = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!_canResend)
          Center(
            child: Text(
              _countdownLabel,
              style: const TextStyle(
                color: AppColors.burgundy,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: TextButton(
            onPressed: _canResend && !widget.isBusy ? widget.onResend : null,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.burgundy,
              disabledForegroundColor: AppColors.subtitle.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppLayout.borderRadius),
              ),
            ),
            child: Text(
              'Kodni qayta yuborish',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                decoration: _canResend ? TextDecoration.underline : null,
                decorationColor: AppColors.gold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
