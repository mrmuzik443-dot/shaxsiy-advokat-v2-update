import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/otp_page.dart';

class LawyerRegisterPage extends StatefulWidget {
  const LawyerRegisterPage({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.phone,
  });

  final String firstName;
  final String lastName;
  final String phone;

  @override
  State<LawyerRegisterPage> createState() => _LawyerRegisterPageState();
}

class _LawyerRegisterPageState extends State<LawyerRegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _licenseController = TextEditingController();
  final _specializationsController = TextEditingController();
  final _experienceController = TextEditingController();
  final _regionController = TextEditingController();
  final _districtController = TextEditingController();
  final _officeAddressController = TextEditingController();
  final _aboutController = TextEditingController();
  final _languagesController = TextEditingController();
  final _priceFromController = TextEditingController();
  final _avatarUrlController = TextEditingController();
  final _certificateUrlsController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _licenseController.dispose();
    _specializationsController.dispose();
    _experienceController.dispose();
    _regionController.dispose();
    _districtController.dispose();
    _officeAddressController.dispose();
    _aboutController.dispose();
    _languagesController.dispose();
    _priceFromController.dispose();
    _avatarUrlController.dispose();
    _certificateUrlsController.dispose();
    super.dispose();
  }

  List<String> _splitList(String value) {
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Future<void> _onSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final phone = PhoneFormatter.normalize(widget.phone);

    try {
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OtpPage(
            firstName: widget.firstName,
            lastName: widget.lastName,
            role: UserRoles.lawyer,
            phoneNumber: phone,
            isRegistration: true,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Advokat ro\'yxatdan o\'tishda xatolik yuz berdi. Qayta urinib ko\'ring.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName ni kiriting';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email ni kiriting';
    }
    if (!value.contains('@')) {
      return 'To\'g\'ri email kiriting';
    }
    return null;
  }

  String? _validateInt(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName ni kiriting';
    }
    if (int.tryParse(value.trim()) == null) {
      return '$fieldName raqam bo\'lishi kerak';
    }
    return null;
  }

  String? _validateDouble(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName ni kiriting';
    }
    if (double.tryParse(value.trim()) == null) {
      return '$fieldName raqam bo\'lishi kerak';
    }
    return null;
  }

  String? _validateList(String? value, String fieldName) {
    if (_splitList(value ?? '').isEmpty) {
      return '$fieldName ni kiriting';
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
        title: const Text('Advokat ma\'lumotlari'),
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
                    _buildReadOnlyField('Ism', widget.firstName),
                    const SizedBox(height: 12),
                    _buildReadOnlyField('Familiya', widget.lastName),
                    const SizedBox(height: 12),
                    _buildReadOnlyField(
                      'Telefon',
                      PhoneFormatter.toInternational(widget.phone),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Email',
                      controller: _emailController,
                      hintText: 'example@mail.com',
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Litsenziya raqami',
                      controller: _licenseController,
                      hintText: 'Litsenziya raqamini kiriting',
                      validator: (v) => _validateRequired(v, 'Litsenziya raqami'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Mutaxassisliklar',
                      controller: _specializationsController,
                      hintText: 'Jinoiy, Fuqarolik (vergul bilan)',
                      validator: (v) => _validateList(v, 'Mutaxassisliklar'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Tajriba (yil)',
                      controller: _experienceController,
                      hintText: '5',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) => _validateInt(v, 'Tajriba'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Viloyat',
                      controller: _regionController,
                      hintText: 'Toshkent viloyati',
                      validator: (v) => _validateRequired(v, 'Viloyat'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Tuman',
                      controller: _districtController,
                      hintText: 'Yunusobod',
                      validator: (v) => _validateRequired(v, 'Tuman'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Ofis manzili',
                      controller: _officeAddressController,
                      hintText: 'To\'liq manzil',
                      validator: (v) => _validateRequired(v, 'Ofis manzili'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'O\'zingiz haqingizda',
                      controller: _aboutController,
                      hintText: 'Qisqa tavsif',
                      maxLines: 4,
                      validator: (v) => _validateRequired(v, 'Tavsif'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Tilllar',
                      controller: _languagesController,
                      hintText: 'O\'zbek, Rus (vergul bilan)',
                      validator: (v) => _validateList(v, 'Tilllar'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Narxi (so\'m dan)',
                      controller: _priceFromController,
                      hintText: '500000',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) => _validateDouble(v, 'Narx'),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Avatar URL (ixtiyoriy)',
                      controller: _avatarUrlController,
                      hintText: 'https://...',
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Sertifikat URLlari (ixtiyoriy)',
                      controller: _certificateUrlsController,
                      hintText: 'https://..., https://...',
                      keyboardType: TextInputType.url,
                    ),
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
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _onSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.burgundy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppLayout.borderRadius),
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

  Widget _buildReadOnlyField(String label, String value) {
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppLayout.borderRadius),
            border: Border.all(
              color: AppColors.burgundy.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: AppColors.burgundy.withValues(alpha: 0.7),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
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
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          style: const TextStyle(
            color: AppColors.burgundy,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(color: AppColors.hint, fontSize: 16),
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
              borderSide: const BorderSide(color: AppColors.burgundy, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
