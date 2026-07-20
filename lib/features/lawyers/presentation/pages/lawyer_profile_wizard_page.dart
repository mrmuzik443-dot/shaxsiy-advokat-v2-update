import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/core/utils/phone_formatter.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_exception.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_office.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_area.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_item.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_services.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_working_hours.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_registration_data.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/wizard/wizard_service_config.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/wizard/wizard_shared.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/wizard/wizard_steps.dart';

class LawyerProfileWizardPage extends StatefulWidget {
  const LawyerProfileWizardPage({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.phone,
  });

  final String firstName;
  final String lastName;
  final String phone;

  @override
  State<LawyerProfileWizardPage> createState() =>
      _LawyerProfileWizardPageState();
}

class _LawyerProfileWizardPageState extends State<LawyerProfileWizardPage> {
  static const _totalSteps = 7;

  final _repository = FirestoreLawyerRepository();
  final _pageController = PageController();
  final _imagePicker = ImagePicker();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _licenseController = TextEditingController();
  final _lawFirmController = TextEditingController();

  int _currentPage = 0;
  bool _isLoading = false;
  String? _errorMessage;

  DateTime? _birthDate;
  DateTime? _licenseIssueDate;
  int _experienceYears = 0;
  String? _gender;
  String _workType = 'independent';

  String? _officeRegion;
  String? _officeDistrict;
  bool _coverageOnline = false;
  bool _coverageOfficeOnly = false;
  bool _coverageAdditionalRegions = false;
  bool _coverageEntireUzbekistan = false;
  final Set<String> _additionalRegions = {};

  String? _avatarPath;
  Uint8List? _avatarBytes;
  final Set<String> _practiceAreas = {};
  final Set<String> _languages = {};
  late final List<WizardServiceConfig> _services;
  late final List<WizardDaySchedule> _schedule;
  late final List<WizardDocumentUpload> _documents;

  @override
  void initState() {
    super.initState();
    _firstNameController.text = widget.firstName;
    _lastNameController.text = widget.lastName;
    _services = createDefaultServiceConfigs();
    _schedule = createDefaultWeekSchedule();
    _documents = [
      WizardDocumentUpload(id: 'passport', title: 'Pasport'),
      WizardDocumentUpload(id: 'license', title: 'Advokat litsenziyasi'),
      WizardDocumentUpload(id: 'certificate', title: 'Advokat guvohnomasi'),
    ];
  }

  @override
  void dispose() {
    _pageController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _emailController.dispose();
    _licenseController.dispose();
    _lawFirmController.dispose();
    super.dispose();
  }

  double get _progress => (_currentPage + 1) / _totalSteps;

  int get _displayStep =>
      _currentPage >= _totalSteps ? _totalSteps : _currentPage + 1;

  bool get _isSummaryPage => _currentPage == _totalSteps;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  String? _validateEmailIfProvided(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!value.contains('@')) {
      return 'To\'g\'ri email kiriting';
    }
    return null;
  }

  bool _validateCurrentStep() {
    switch (_currentPage) {
      case 0:
        if (_firstNameController.text.trim().isEmpty) {
          _showError('Ism ni kiriting');
          return false;
        }
        if (_lastNameController.text.trim().isEmpty) {
          _showError('Familiya ni kiriting');
          return false;
        }
        final emailError = _validateEmailIfProvided(_emailController.text);
        if (emailError != null) {
          _showError(emailError);
          return false;
        }
        return true;
      case 1:
        if (_licenseController.text.trim().isEmpty) {
          _showError('Litsenziya raqamini kiriting');
          return false;
        }
        return true;
      case 2:
        if (_practiceAreas.isEmpty) {
          _showError('Kamida bitta mutaxassislik yo\'nalishini tanlang');
          return false;
        }
        return true;
      case 3:
        if (_officeRegion == null || _officeRegion!.trim().isEmpty) {
          _showError('Ofis viloyatini tanlang');
          return false;
        }
        if (_officeDistrict == null || _officeDistrict!.trim().isEmpty) {
          _showError('Ofis tumanini tanlang');
          return false;
        }
        if (!_coverageOnline &&
            !_coverageOfficeOnly &&
            !_coverageAdditionalRegions &&
            !_coverageEntireUzbekistan) {
          _showError('Kamida bitta xizmat ko\'rsatish hududini tanlang');
          return false;
        }
        if (_coverageAdditionalRegions &&
            !_coverageEntireUzbekistan &&
            _additionalRegions.isEmpty) {
          _showError('Qo\'shimcha viloyatlardan kamida bittasini tanlang');
          return false;
        }
        return true;
      case 4:
        final enabled = _services.where((s) => s.enabled).toList();
        if (enabled.isEmpty) {
          _showError('Kamida bitta xizmatni yoqing');
          return false;
        }
        for (final service in enabled) {
          if (double.tryParse(service.price.trim()) == null ||
              service.price.trim().isEmpty) {
            _showError('${service.title} uchun narxni kiriting');
            return false;
          }
          if (service.firstConsultationFree &&
              (service.freeMinutes.trim().isEmpty ||
                  int.tryParse(service.freeMinutes.trim()) == null)) {
            _showError('${service.title} uchun bepul daqiqani kiriting');
            return false;
          }
        }
        return true;
      case 5:
        if (_languages.isEmpty) {
          _showError('Kamida bitta tilni tanlang');
          return false;
        }
        return true;
      case 6:
        return true;
      default:
        return true;
    }
  }

  Future<void> _pickAvatar() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _avatarPath = file.path;
      _avatarBytes = bytes;
    });
  }

  Future<void> _pickDocument(WizardDocumentUpload doc) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    setState(() {
      doc.fileName = file.name;
      doc.isUploaded = true;
    });
  }

  String _composeOfficeAddress() {
    final firm = _lawFirmController.text.trim();
    if (firm.isNotEmpty) return firm;
    return '${_officeRegion ?? ''}, ${_officeDistrict ?? ''}';
  }

  String _composeCoverageSummary() {
    final parts = <String>[];
    if (_coverageOnline) parts.add('Online maslahat');
    if (_coverageOfficeOnly) {
      parts.add('Faqat ofis hududi: $_officeRegion');
    }
    if (_coverageEntireUzbekistan) {
      parts.add('Butun O\'zbekiston');
    } else if (_coverageAdditionalRegions && _additionalRegions.isNotEmpty) {
      parts.add('Qo\'shimcha hududlar: ${_additionalRegions.join(', ')}');
    }
    return parts.join('; ');
  }

  double _minServicePrice() {
    final prices = _services
        .where((s) => s.enabled)
        .map((s) => double.tryParse(s.price.trim()))
        .whereType<double>()
        .toList();
    if (prices.isEmpty) return 0;
    prices.sort();
    return prices.first;
  }

  LawyerRegistrationData _buildRegistrationData() {
    return LawyerRegistrationData(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      phone: PhoneFormatter.normalize(widget.phone),
      fatherName: _middleNameController.text.trim(),
      gender: _gender ?? '',
      birthDate: _birthDate,
      email: _emailController.text.trim(),
      licenseNumber: _licenseController.text.trim(),
      licenseIssueDate: _licenseIssueDate,
      experience: _experienceYears,
      workType: _workType,
      lawFirmName: _lawFirmController.text.trim(),
      specializations: _practiceAreas.toList(),
      languages: _languages.toList(),
      office: LawyerOffice(
        region: _officeRegion!.trim(),
        district: _officeDistrict!.trim(),
        address: _composeOfficeAddress(),
      ),
      serviceArea: LawyerServiceArea(
        nationwide: _coverageEntireUzbekistan,
        online: _coverageOnline,
        regions: _coverageAdditionalRegions && !_coverageEntireUzbekistan
            ? _additionalRegions.toList()
            : const [],
      ),
      services: _mapServices(),
      workingHours: _mapWorkingHours(),
      about: '',
      avatarUrl: _avatarPath ?? '',
    );
  }

  LawyerServices _mapServices() {
    LawyerServiceItem mapItem(WizardServiceConfig config) {
      return LawyerServiceItem(
        enabled: config.enabled,
        firstConsultationFree: config.firstConsultationFree,
        freeMinutes: int.tryParse(config.freeMinutes.trim()) ?? 0,
        price: double.tryParse(config.price.trim()) ?? 0,
        billingMethod: config.billing,
      );
    }

    LawyerServiceItem itemFor(String id) {
      final config = _services.firstWhere(
        (service) => service.id == id,
        orElse: () => WizardServiceConfig(id: id, emoji: '', title: ''),
      );
      return mapItem(config);
    }

    return LawyerServices(
      video: itemFor('video'),
      phone: itemFor('phone'),
      chat: itemFor('chat'),
      offline: itemFor('offline'),
      documents: itemFor('document'),
      court: itemFor('court'),
    );
  }

  LawyerWorkingHours _mapWorkingHours() {
    return {
      for (final day in _schedule)
        day.label: LawyerDayHours(
          enabled: day.enabled,
          start: day.start,
          end: day.end,
        ),
    };
  }

  List<String> _buildSummaryLines() {
    final email = _emailController.text.trim();
    return [
      '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
      PhoneFormatter.toInternational(widget.phone),
      if (email.isNotEmpty) email,
      'Litsenziya: ${_licenseController.text.trim()}',
      'Tajriba: $_experienceYears yil',
      'Mutaxassislik: ${_practiceAreas.join(', ')}',
      'Ofis: $_officeRegion, $_officeDistrict',
      if (_composeCoverageSummary().isNotEmpty)
        'Xizmat hududi: ${_composeCoverageSummary()}',
      'Tilllar: ${_languages.join(', ')}',
      'Narxi: ${_minServicePrice().toStringAsFixed(0)} UZS dan',
      if (_avatarPath != null) 'Profil rasmi yuklandi',
      if (_documents.any((d) => d.isUploaded))
        'Hujjatlar: ${_documents.where((d) => d.isUploaded).length} ta',
    ];
  }

  Future<void> _onSubmit() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _errorMessage = 'Avval tizimga kiring.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = _buildRegistrationData();

      await _repository.completeLawyerProfile(uid: uid, data: data);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Profilni saqlashda xatolik yuz berdi. Qayta urinib ko\'ring.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goNext() {
    if (!_validateCurrentStep()) return;

    if (_currentPage < _totalSteps) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _goBack() {
    if (_currentPage == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    _pageController.previousPage(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _onOfficeRegionChanged(String? value) {
    setState(() {
      _officeRegion = value;
      _officeDistrict = null;
    });
  }

  void _onWorkTypeChanged(String value) {
    setState(() {
      _workType = value;
      if (value == 'independent') {
        _lawFirmController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: AppLayout.maxContentWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WizardProgressHeader(
                  currentStep: _displayStep,
                  totalSteps: _totalSteps,
                  progress: _progress.clamp(0, 1),
                  onBack: _goBack,
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    children: [
                      WizardPersonalStep(
                        firstNameController: _firstNameController,
                        lastNameController: _lastNameController,
                        middleNameController: _middleNameController,
                        emailController: _emailController,
                        birthDate: _birthDate,
                        onBirthDateChanged: (value) =>
                            setState(() => _birthDate = value),
                        gender: _gender,
                        onGenderChanged: (value) =>
                            setState(() => _gender = value),
                        avatarLabel: _avatarBytes != null
                            ? 'Rasm tanlandi'
                            : 'Profil rasmini yuklang',
                        avatarPath: _avatarPath,
                        avatarBytes: _avatarBytes,
                        onPickAvatar: _pickAvatar,
                      ),
                      WizardLawyerInfoStep(
                        licenseController: _licenseController,
                        licenseIssueDate: _licenseIssueDate,
                        onLicenseIssueDateChanged: (value) =>
                            setState(() => _licenseIssueDate = value),
                        experienceYears: _experienceYears,
                        onExperienceChanged: (value) =>
                            setState(() => _experienceYears = value),
                        lawFirmController: _lawFirmController,
                        workType: _workType,
                        onWorkTypeChanged: _onWorkTypeChanged,
                      ),
                      WizardPracticeAreasStep(
                        selected: _practiceAreas,
                        onToggle: (area) {
                          setState(() {
                            if (_practiceAreas.contains(area)) {
                              _practiceAreas.remove(area);
                            } else {
                              _practiceAreas.add(area);
                            }
                          });
                        },
                      ),
                      WizardRegionStep(
                        officeRegion: _officeRegion,
                        officeDistrict: _officeDistrict,
                        onOfficeRegionChanged: _onOfficeRegionChanged,
                        onOfficeDistrictChanged: (value) =>
                            setState(() => _officeDistrict = value),
                        coverageOnline: _coverageOnline,
                        coverageOfficeOnly: _coverageOfficeOnly,
                        coverageAdditionalRegions: _coverageAdditionalRegions,
                        coverageEntireUzbekistan: _coverageEntireUzbekistan,
                        additionalRegions: _additionalRegions,
                        onCoverageOnlineChanged: (value) =>
                            setState(() => _coverageOnline = value),
                        onCoverageOfficeOnlyChanged: (value) =>
                            setState(() => _coverageOfficeOnly = value),
                        onCoverageAdditionalRegionsChanged: (value) => setState(
                          () => _coverageAdditionalRegions = value,
                        ),
                        onCoverageEntireUzbekistanChanged: (value) => setState(
                          () {
                            _coverageEntireUzbekistan = value;
                            if (value) {
                              _coverageAdditionalRegions = false;
                              _additionalRegions.clear();
                            }
                          },
                        ),
                        onAdditionalRegionToggle: (region) {
                          setState(() {
                            if (_additionalRegions.contains(region)) {
                              _additionalRegions.remove(region);
                            } else {
                              _additionalRegions.add(region);
                            }
                          });
                        },
                      ),
                      WizardServicesStep(
                        services: _services,
                        onChanged: () => setState(() {}),
                      ),
                      WizardLanguagesStep(
                        selectedLanguages: _languages,
                        onLanguageToggle: (lang) {
                          setState(() {
                            if (_languages.contains(lang)) {
                              _languages.remove(lang);
                            } else {
                              _languages.add(lang);
                            }
                          });
                        },
                        schedule: _schedule,
                        onScheduleChanged: () => setState(() {}),
                      ),
                      WizardDocumentsStep(
                        documents: _documents,
                        onPickDocument: _pickDocument,
                      ),
                      WizardSummaryStep(
                        summaryLines: _buildSummaryLines(),
                        isLoading: _isLoading,
                        errorMessage: _errorMessage,
                        onSubmit: _onSubmit,
                      ),
                    ],
                  ),
                ),
                if (!_isSummaryPage)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        HomeLayout.screenPadding,
                        8,
                        HomeLayout.screenPadding,
                        16,
                      ),
                      child: SizedBox(
                        height: 56,
                        child: FilledButton(
                          onPressed: _goNext,
                          style: FilledButton.styleFrom(
                            backgroundColor: HomeColors.burgundy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(HomeLayout.cardRadius),
                            ),
                          ),
                          child: Text(
                            _currentPage == _totalSteps - 1
                                ? 'Ko\'rib chiqish'
                                : 'Keyingi',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
