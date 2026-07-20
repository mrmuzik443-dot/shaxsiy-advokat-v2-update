import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_repository.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/otp_page.dart';
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const List<String> _userRoles = [
    UserRoles.client,
    UserRoles.lawyer,
  ];

  final _authRepository = AuthRepository();

  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();

  String? _selectedRole;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final phoneNumber = PhoneFormatter.normalize(_phoneController.text);
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final role = _selectedRole!;

    try {
      String? userDocumentId;

      if (role == UserRoles.client) {
        userDocumentId = await _authRepository.registerClient(
          firstName: firstName,
          lastName: lastName,
          phone: phoneNumber,
        );
      }

      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OtpPage(
            firstName: firstName,
            lastName: lastName,
            role: role,
            phoneNumber: phoneNumber,
            userDocumentId: userDocumentId,
            isRegistration: true,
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
        _errorMessage = 'Ro\'yxatdan o\'tishda xatolik yuz berdi. Qayta urinib ko\'ring.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName ni kiriting';
    }
    return null;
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.burgundy,
        elevation: 0,
        title: const Text('Ro\'yxatdan o\'tish'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: AppLayout.maxContentWidth,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.horizontalPadding,
                vertical: 16,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTextField(
                      label: 'Ism',
                      controller: _firstNameController,
                      hintText: 'Ismingizni kiriting',
                      validator: (value) => _validateRequired(value, 'Ism'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Familiya',
                      controller: _lastNameController,
                      hintText: 'Familiyangizni kiriting',
                      validator: (value) => _validateRequired(value, 'Familiya'),
                    ),
                    const SizedBox(height: 16),
                    _buildRoleField(),
                    const SizedBox(height: 16),
                    _buildPhoneField(),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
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
                    _buildContinueButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.burgundy,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          style: const TextStyle(
            color: AppColors.burgundy,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          decoration: _inputDecoration(hintText),
        ),
      ],
    );
  }

  Widget _buildRoleField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foydalanuvchi roli',
          style: TextStyle(
            color: AppColors.burgundy,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedRole,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Foydalanuvchi rolini tanlang';
            }
            return null;
          },
          hint: const Text(
            'Rolni tanlang',
            style: TextStyle(
              color: AppColors.hint,
              fontSize: 16,
            ),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.burgundy,
          ),
          dropdownColor: Colors.white,
          decoration: _inputDecoration('Rolni tanlang'),
          style: const TextStyle(
            color: AppColors.burgundy,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          items: _userRoles
              .map(
                (role) => DropdownMenuItem<String>(
                  value: role,
                  child: Text(role),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedRole = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    return FormField<String>(
      validator: (_) => _validatePhone(_phoneController.text),
      autovalidateMode: AutovalidateMode.disabled,
      builder: (field) {
        final borderColor = field.hasError
            ? Colors.red
            : AppColors.burgundy.withValues(alpha: 0.12);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Telefon raqam',
              style: TextStyle(
                color: AppColors.burgundy,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppLayout.borderRadius),
                border: Border.all(color: borderColor),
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
                    color: AppColors.burgundy.withValues(alpha: 0.05),
                    alignment: Alignment.center,
                    child: const Text(
                      '+998',
                      style: TextStyle(
                        color: AppColors.burgundy,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: AppColors.burgundy.withValues(alpha: 0.1),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(9),
                      ],
                      onChanged: field.didChange,
                      style: const TextStyle(
                        color: AppColors.burgundy,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.6,
                      ),
                      decoration: const InputDecoration(
                        hintText: '90 123 45 67',
                        hintStyle: TextStyle(
                          color: AppColors.hint,
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (field.hasError) ...[
              const SizedBox(height: 6),
              Text(
                field.errorText!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      height: 58,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onContinue,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.burgundy,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppLayout.borderRadius),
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
                'Davom etish',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: AppColors.hint,
        fontSize: 16,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppLayout.borderRadius),
        borderSide: BorderSide(
          color: AppColors.burgundy.withValues(alpha: 0.12),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppLayout.borderRadius),
        borderSide: BorderSide(
          color: AppColors.burgundy.withValues(alpha: 0.12),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppLayout.borderRadius),
        borderSide: const BorderSide(
          color: AppColors.burgundy,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppLayout.borderRadius),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppLayout.borderRadius),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }
}
