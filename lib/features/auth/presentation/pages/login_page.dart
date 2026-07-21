import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/login_audit_logger.dart';
import 'package:shaxsiy_advokat_v2/features/auth/password/data/password_auth_service.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/navigation/post_auth_navigation.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/otp_page.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/register_page.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.fromGuestGate = false});

  /// True when opened from Guest Mode after the user tapped a protected feature.
  final bool fromGuestGate;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const Color _backgroundColor = Color(0xFFF8F5F2);
  static const Color _burgundy = Color(0xFF5B0F1D);
  static const Color _gold = Color(0xFFC9A14A);
  static const Color _subtitleColor = Color(0xFF6B6B6B);
  static const Color _hintColor = Color(0xFFB0B0B0);
  static const double _maxContentWidth = 390;
  static const double _horizontalPadding = 20;
  static const double _borderRadius = 18;
  static const String _supportPhoneDisplay = '+998 93 558 25 29';
  static const String _supportPhoneUri = 'tel:+998935582529';

  static const String _wrongPasswordMessage = 'Парол нотўғри.';
  static const String _noPasswordMessage =
      'Бу аккаунт учун ҳали парол ўрнатилмаган. SMS OTP орқали киринг.';

  final _authRepository = AuthRepository();
  final _userRepository = FirestoreUserRepository();
  final _passwordService = PasswordAuthService();
  final _auditLogger = LoginAuditLogger();
  final _postAuthNavigation = PostAuthNavigation();

  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Existing OTP login path — unchanged behavior.
  /// Triggered by "Continue with SMS OTP".
  Future<void> _onContinueWithSmsOtp() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Password field is optional for OTP path; clear its validation noise.
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final phoneNumber = PhoneFormatter.normalize(_phoneController.text);

    AuthFlowLogger.logCurrentUser('login.beforeFindUser');
    AuthFlowLogger.log('login.findUserByPhone phone=$phoneNumber');

    try {
      final user = await _authRepository.findUserByPhone(phoneNumber);

      if (!mounted) {
        AuthFlowLogger.logDecision(
          'login.afterFindUser',
          allowed: false,
          reason: 'LoginPage not mounted',
        );
        return;
      }

      if (user != null) {
        AuthFlowLogger.log(
          'login user found id=${user.id} role=${user.role} -> push OtpPage',
        );
        AuthFlowLogger.logCurrentUser('login.beforeOtpPush');
        if (!mounted) {
          AuthFlowLogger.logDecision(
            'login.pushOtp',
            allowed: false,
            reason: 'LoginPage not mounted',
          );
          return;
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OtpPage(
              phoneNumber: phoneNumber,
              userDocumentId: user.id,
              firstName: user.firstName,
              lastName: user.lastName,
              role: user.role,
            ),
          ),
        );
        return;
      }

      // Project rule: any phone number not already registered as a lawyer
      // must be auto-registered as a client — never rejected and never
      // shown a manual registration step. Lawyer accounts are still only
      // ever created through the explicit lawyer registration workflow
      // (findUserByPhone above already checked the `lawyers` collection).
      AuthFlowLogger.log(
        'login unknown phone -> auto-registering as client phone=$phoneNumber',
      );
      final userDocumentId = await _authRepository.registerClient(
        firstName: '',
        lastName: '',
        phone: phoneNumber,
      );

      if (!mounted) return;

      AuthFlowLogger.logCurrentUser('login.beforeAutoClientOtpPush');
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OtpPage(
            phoneNumber: phoneNumber,
            userDocumentId: userDocumentId,
            firstName: '',
            lastName: '',
            role: UserRoles.client,
          ),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Kirishda xatolik yuz berdi. Qayta urinib ko\'ring.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Password login: find user → verify hash → Firebase Auth → Home.
  Future<void> loginWithPassword() async {
    FocusScope.of(context).unfocus();

    final phoneError = _validatePhone(_phoneController.text);
    final passwordError = _validatePasswordPlaceholder(_passwordController.text);

    if (phoneError != null || passwordError != null) {
      setState(() {
        _errorMessage = phoneError ?? passwordError;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final phone = PhoneFormatter.normalize(_phoneController.text);
    final plainPassword = _passwordController.text;

    try {
      final user = await _userRepository.findByPhone(phone);
      if (!mounted) return;

      if (user == null) {
        await _auditLogger.passwordLoginFailed(phone: phone);
        setState(() {
          _errorMessage = _noPasswordMessage;
        });
        return;
      }

      final hasPassword = await _passwordService.hasPasswordConfigured(
        userId: user.id,
      );
      if (!mounted) return;

      if (!hasPassword) {
        await _auditLogger.passwordNotConfigured(
          phone: phone,
          userId: user.id,
        );
        setState(() {
          _errorMessage = _noPasswordMessage;
        });
        return;
      }

      final passwordOk = await _passwordService.verifyPassword(
        userId: user.id,
        plainPassword: plainPassword,
      );
      if (!mounted) return;

      if (!passwordOk) {
        await _auditLogger.passwordLoginFailed(
          phone: phone,
          userId: user.id,
        );
        setState(() {
          _errorMessage = _wrongPasswordMessage;
        });
        return;
      }

      // Hash verified — establish Firebase Auth session (email linked at reset).
      await _passwordService.signInWithPhonePassword(
        normalizedPhone: phone,
        plainPassword: plainPassword,
      );

      await _userRepository.updateLastLogin(
        phone: phone,
        userDocumentId: user.id,
      );

      await _auditLogger.passwordLoginSuccess(
        phone: phone,
        userId: user.id,
      );

      if (!mounted) return;
      await _postAuthNavigation.navigate(context, user: user);
    } on AuthException catch (error) {
      if (!mounted) return;
      await _auditLogger.passwordLoginFailed(phone: phone);
      setState(() {
        final code = error.firebaseCode ?? '';
        if (code == 'wrong-password' ||
            code == 'invalid-credential' ||
            code == 'user-not-found' ||
            code == 'INVALID_LOGIN_CREDENTIALS') {
          // Hash may be valid but Firebase Email/Password not linked yet.
          _errorMessage =
              '$_wrongPasswordMessage Forgot Password orqali parolni '
              'qayta o\'rnating.';
        } else {
          _errorMessage = error.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      await _auditLogger.passwordLoginFailed(phone: phone);
      setState(() {
        _errorMessage = 'Kirishda xatolik yuz berdi. Qayta urinib ko\'ring.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onForgotPasswordTap() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ForgotPasswordPage(),
      ),
    );
  }

  void _navigateToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RegisterPage(),
      ),
    );
  }

  void _onRegisterTap() {
    FocusScope.of(context).unfocus();
    _navigateToRegister();
  }

  Future<void> _openSupportDialer() async {
    final uri = Uri.parse(_supportPhoneUri);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      throw Exception('Cannot open phone dialer');
    }
  }

  String? _validatePhone(String? value) {
    final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.isEmpty) {
      return 'Telefon raqamini kiriting';
    }
    if (digits.length != 9) {
      return 'Telefon raqami 9 ta raqamdan iborat bo\'lishi kerak';
    }
    return null;
  }

  /// Placeholder validation only — does not authenticate.
  String? _validatePasswordPlaceholder(String? value) {
    final password = value ?? '';
    if (password.trim().isEmpty) {
      return 'Parolni kiriting';
    }
    if (password.length < 8) {
      return 'Parol kamida 8 ta belgidan iborat bo\'lishi kerak';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: _maxContentWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
              child: Center(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: _buildLogo()),
                        const SizedBox(height: 20),
                        _buildTitle(),
                        const SizedBox(height: 8),
                        _buildSubtitle(),
                        const SizedBox(height: 24),
                        _buildPhoneField(),
                        const SizedBox(height: 14),
                        _buildPasswordField(),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading ? null : _onForgotPasswordTap,
                            style: TextButton.styleFrom(
                              foregroundColor: _burgundy,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _buildPasswordLoginButton(),
                        const SizedBox(height: 12),
                        _buildSmsOtpButton(),
                        const SizedBox(height: 16),
                        _buildRegisterText(),
                        const SizedBox(height: 16),
                        _buildSupportContact(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 140,
      height: 140,
      decoration: BoxDecoration(
        color: _burgundy,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _burgundy.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(
        Icons.gavel_rounded,
        size: 64,
        color: _gold,
      ),
    );
  }

  Widget _buildTitle() {
    return const Text(
      'Shaxsiy Advokat ilovasiga xush kelibsiz!',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _burgundy,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        height: 1.3,
      ),
    );
  }

  Widget _buildSubtitle() {
    return const Text(
      'Huquqiy masalalaringiz uchun ishonchli yordam.',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _subtitleColor,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Telefon raqam',
          style: TextStyle(
            color: _burgundy,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_borderRadius),
            border: Border.all(
              color: _burgundy.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              Container(
                width: 88,
                height: double.infinity,
                color: _burgundy.withValues(alpha: 0.05),
                alignment: Alignment.center,
                child: const Text(
                  '+998',
                  style: TextStyle(
                    color: _burgundy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: _burgundy.withValues(alpha: 0.1),
              ),
              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  style: const TextStyle(
                    color: _burgundy,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.6,
                  ),
                  decoration: const InputDecoration(
                    hintText: '90 123 45 67',
                    hintStyle: TextStyle(
                      color: _hintColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    isDense: true,
                  ),
                  validator: _validatePhone,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Parol',
          style: TextStyle(
            color: _burgundy,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_borderRadius),
            border: Border.all(
              color: _burgundy.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            // Not required for OTP path — password auth not connected yet.
            autovalidateMode: AutovalidateMode.disabled,
            style: const TextStyle(
              color: _burgundy,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: 'Parolingizni kiriting',
              hintStyle: const TextStyle(
                color: _hintColor,
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 18,
              ),
              isDense: true,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: _burgundy.withValues(alpha: 0.7),
                ),
                tooltip: _obscurePassword ? 'Ko\'rsatish' : 'Yashirish',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordLoginButton() {
    return SizedBox(
      height: 58,
      child: ElevatedButton(
        onPressed: _isLoading ? null : loginWithPassword,
        style: ElevatedButton.styleFrom(
          backgroundColor: _burgundy,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_borderRadius),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Kirish',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
      ),
    );
  }

  Widget _buildSmsOtpButton() {
    return SizedBox(
      height: 58,
      child: OutlinedButton(
        onPressed: _isLoading ? null : _onContinueWithSmsOtp,
        style: OutlinedButton.styleFrom(
          foregroundColor: _burgundy,
          side: BorderSide(color: _burgundy.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_borderRadius),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _burgundy,
                ),
              )
            : const Text(
                'Continue with SMS OTP',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
      ),
    );
  }

  Widget _buildRegisterText() {
    return GestureDetector(
      onTap: _onRegisterTap,
      behavior: HitTestBehavior.opaque,
      child: Text.rich(
        TextSpan(
          style: const TextStyle(
            fontSize: 14,
            color: _subtitleColor,
            height: 1.4,
          ),
          children: [
            const TextSpan(text: 'Hisobingiz yo\'qmi? '),
            TextSpan(
              text: 'Ro\'yxatdan o\'tish',
              style: TextStyle(
                color: _burgundy,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: _gold,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildSupportContact() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Ilova bo\'yicha murojaat uchun:',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _subtitleColor,
            fontSize: 12,
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: _openSupportDialer,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              '📞 $_supportPhoneDisplay',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _burgundy,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
