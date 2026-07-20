import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/providers/profile_providers.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class PersonalInfoPage extends ConsumerStatefulWidget {
  const PersonalInfoPage({super.key});

  @override
  ConsumerState<PersonalInfoPage> createState() => _PersonalInfoPageState();
}

class _PersonalInfoPageState extends ConsumerState<PersonalInfoPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _districtController = TextEditingController();
  final _addressController = TextEditingController();

  Stream<UserProfile?>? _profileStream;
  String _phone = '';
  String _gender = '';
  String _region = '';
  DateTime? _birthDate;
  bool _initialized = false;
  bool _isSaving = false;

  List<String> get _regions => LawyerFilterOptions.regions
      .where((region) => region != LawyerFilterOptions.allRegions)
      .toList();

  Stream<UserProfile?> get _stream =>
      _profileStream ??=
          ref.read(profileRepositoryProvider).watchCurrentUserProfile();

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _districtController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _populateForm(UserProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _firstNameController.text = profile.firstName;
    _lastNameController.text = profile.lastName;
    _emailController.text = profile.email;
    _districtController.text = profile.district;
    _addressController.text = profile.address;
    _phone = profile.phone;
    _gender = profile.gender;
    _region = profile.region;
    _birthDate = profile.birthDate;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(1940),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(profileRepositoryProvider).updatePersonalInfo(
            PersonalInfoUpdate(
              firstName: _firstNameController.text,
              lastName: _lastNameController.text,
              email: _emailController.text,
              region: _region,
              district: _districtController.text,
              gender: _gender,
              birthDate: _birthDate,
              address: _addressController.text,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ma\'lumotlar saqlandi'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: const Text(
          'Shaxsiy ma\'lumotlar',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: StreamBuilder<UserProfile?>(
        stream: _stream,
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          }

          final profile = snapshot.data;
          if (profile != null) {
            _populateForm(profile);
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildField(
                  label: 'Ism',
                  controller: _firstNameController,
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Ism kiriting' : null,
                ),
                const SizedBox(height: 12),
                _buildField(
                  label: 'Familiya',
                  controller: _lastNameController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Familiya kiriting'
                      : null,
                ),
                const SizedBox(height: 12),
                _buildReadOnlyField(
                  label: 'Telefon',
                  value: ProfileFormatters.formatPhone(_phone),
                ),
                const SizedBox(height: 12),
                _buildField(
                  label: 'Email',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                _buildDropdown(
                  label: 'Jins',
                  value: _gender.isEmpty ? null : _gender,
                  items: const ['Erkak', 'Ayol'],
                  onChanged: (value) => setState(() => _gender = value ?? ''),
                ),
                const SizedBox(height: 12),
                _DateField(
                  label: 'Tug\'ilgan sana',
                  value: _birthDate == null
                      ? 'Tanlanmagan'
                      : DateFormat('dd.MM.yyyy').format(_birthDate!),
                  onTap: _pickBirthDate,
                ),
                const SizedBox(height: 12),
                _buildDropdown(
                  label: 'Viloyat',
                  value: _regions.contains(_region) ? _region : null,
                  items: _regions,
                  onChanged: (value) => setState(() => _region = value ?? ''),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Viloyat tanlang' : null,
                ),
                const SizedBox(height: 12),
                _buildField(
                  label: 'Tuman',
                  controller: _districtController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Tuman kiriting'
                      : null,
                ),
                const SizedBox(height: 12),
                _buildField(
                  label: 'Address',
                  controller: _addressController,
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeColors.burgundy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Saqlash',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: _inputDecoration(label),
    );
  }

  Widget _buildReadOnlyField({
    required String label,
    required String value,
  }) {
    return InputDecorator(
      decoration: _inputDecoration(label),
      child: Text(
        value,
        style: const TextStyle(color: HomeColors.mutedText),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value != null && value.isNotEmpty ? value : null,
      decoration: _inputDecoration(label),
      items: items
          .map(
            (item) => DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: validator,
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: HomeColors.cardSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: HomeColors.cardSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
        ),
        child: Text(value),
      ),
    );
  }
}
