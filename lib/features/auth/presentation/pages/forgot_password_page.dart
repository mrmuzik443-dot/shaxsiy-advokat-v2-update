import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/otp_page.dart';

/// Step 1 of Forgot Password: enter phone → reuse [OtpPage] for SMS OTP.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const Color _backgroundColor = Color(0xFFF8F5F2);
  static const Color _burgundy = Color(0xFF5B0F1D);
  static const Color _subtitleColor = Color(0xFF6B6B6B);
  static const Color _hintColor = Color(0xFFB0B0B0);
  static const double _borderRadius = 18;

  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _userRepository = FirestoreUserRepository();
  final _authRepository = AuthRepository();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final phone = PhoneFormatter.normalize(_phoneController.text);

    try {
      // Clients only — password metadata lives on `users`.
      final user = await _userRepository.findByPhone(phone);
      if (user == null) {
        // Also try AuthRepository for messaging clarity (lawyer vs missing).
        final any = await _authRepository.findUserByPhone(phone);
        if (!mounted) return;
        setState(() {
          _errorMessage = any != null
              ? 'Parolni tiklash mijoz hisoblari uchun mavjud. '
                  'Advokatlar SMS OTP orqali kiring.'
              : 'Bu telefon raqam bilan foydalanuvchi topilmadi.';
        });
        return;
      }

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OtpPage(
            phoneNumber: phone,
            userDocumentId: user.id,
            firstName: user.firstName,
            lastName: user.lastName,
            role: user.role,
            isPasswordReset: true,
          ),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Parolni tiklashda xatolik yuz berdi. Qayta urinib ko\'ring.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: _burgundy),
        title: const Text(
          'Forgot Password',
          style: TextStyle(
            color: _burgundy,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    const Text(
                      'Telefon raqamingizni kiriting. SMS orqali tasdiqlash '
                      'kodi yuboriladi.',
                      style: TextStyle(
                        color: _subtitleColor,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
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
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 18,
                                ),
                              ),
                              validator: _validatePhone,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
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
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _onContinue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _burgundy,
                          foregroundColor: Colors.white,
                          elevation: 0,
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
                                'SMS OTP yuborish',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
