
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/wizard_region_districts.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/wizard/wizard_service_config.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/wizard/wizard_shared.dart';

class WizardPersonalStep extends StatelessWidget {
  const WizardPersonalStep({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    required this.middleNameController,
    required this.emailController,
    required this.birthDate,
    required this.onBirthDateChanged,
    required this.gender,
    required this.onGenderChanged,
    required this.avatarLabel,
    required this.onPickAvatar,
    this.avatarPath,
    this.avatarBytes,
  });

  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController middleNameController;
  final TextEditingController emailController;
  final DateTime? birthDate;
  final ValueChanged<DateTime> onBirthDateChanged;
  final String? gender;
  final ValueChanged<String> onGenderChanged;
  final String avatarLabel;
  final VoidCallback onPickAvatar;
  final String? avatarPath;
  final Uint8List? avatarBytes;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Shaxsiy ma\'lumotlar',
          subtitle: 'Mijozlar sizni shu ma\'lumotlar orqali taniydi.',
        ),
        const SizedBox(height: 24),
        Center(
          child: GestureDetector(
            onTap: onPickAvatar,
            child: Column(
              children: [
                Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    color: HomeColors.burgundy.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: HomeColors.gold.withValues(alpha: 0.7),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    image: avatarBytes != null
                        ? DecorationImage(
                            image: MemoryImage(avatarBytes!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: avatarBytes == null
                      ? const Icon(
                          Icons.add_a_photo_rounded,
                          color: HomeColors.burgundy,
                          size: 34,
                        )
                      : null,
                ),
                const SizedBox(height: 10),
                Text(
                  avatarLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.burgundy,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        _Field(
          label: 'Ism',
          controller: firstNameController,
        ),
        const SizedBox(height: 16),
        _Field(
          label: 'Familiya',
          controller: lastNameController,
        ),
        const SizedBox(height: 16),
        _Field(
          label: 'Otasining ismi (ixtiyoriy)',
          controller: middleNameController,
          required: false,
        ),
        const SizedBox(height: 16),
        _Field(
          label: 'Email (ixtiyoriy)',
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          required: false,
        ),
        const SizedBox(height: 16),
        WizardDatePickerField(
          label: 'Tug\'ilgan sana',
          value: birthDate,
          onChanged: onBirthDateChanged,
          lastDate: DateTime.now(),
        ),
        const SizedBox(height: 16),
        const Text(
          'Jins',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: HomeColors.burgundy,
          ),
        ),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'Erkak', label: Text('Erkak')),
            ButtonSegment(value: 'Ayol', label: Text('Ayol')),
          ],
          selected: {?gender},
          emptySelectionAllowed: true,
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? Colors.white
                  : HomeColors.burgundy,
            ),
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? HomeColors.burgundy
                  : HomeColors.cardSurface,
            ),
          ),
          onSelectionChanged: (value) {
            if (value.isEmpty) return;
            onGenderChanged(value.first);
          },
        ),
      ],
    );
  }
}

class WizardLawyerInfoStep extends StatelessWidget {
  const WizardLawyerInfoStep({
    super.key,
    required this.licenseController,
    required this.licenseIssueDate,
    required this.onLicenseIssueDateChanged,
    required this.experienceYears,
    required this.onExperienceChanged,
    required this.lawFirmController,
    required this.workType,
    required this.onWorkTypeChanged,
  });

  final TextEditingController licenseController;
  final DateTime? licenseIssueDate;
  final ValueChanged<DateTime> onLicenseIssueDateChanged;
  final int experienceYears;
  final ValueChanged<int> onExperienceChanged;
  final TextEditingController lawFirmController;
  final String workType;
  final ValueChanged<String> onWorkTypeChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Advokat ma\'lumotlari',
          subtitle: 'Kasbiy ma\'lumotlaringizni kiriting.',
        ),
        const SizedBox(height: 24),
        _Field(
          label: 'Litsenziya raqami',
          controller: licenseController,
        ),
        const SizedBox(height: 16),
        WizardDatePickerField(
          label: 'Litsenziya berilgan sana',
          value: licenseIssueDate,
          onChanged: onLicenseIssueDateChanged,
          lastDate: DateTime.now(),
        ),
        const SizedBox(height: 16),
        WizardNumberStepper(
          label: 'Tajriba (yil)',
          value: experienceYears,
          onChanged: onExperienceChanged,
          suffix: 'yil',
        ),
        const SizedBox(height: 20),
        WizardShared.blockLabel('Ishlash turi'),
        const SizedBox(height: 12),
        _WorkTypeTile(
          title: 'Mustaqil advokat',
          subtitle: 'Shaxsiy amaliyot',
          selected: workType == 'independent',
          onTap: () => onWorkTypeChanged('independent'),
        ),
        const SizedBox(height: 10),
        _WorkTypeTile(
          title: 'Yuridik firmada ishlayman',
          subtitle: 'Jamoa bilan ishlash',
          selected: workType == 'firm',
          onTap: () => onWorkTypeChanged('firm'),
        ),
        if (workType == 'firm') ...[
          const SizedBox(height: 16),
          _Field(
            label: 'Yuridik firma (ixtiyoriy)',
            controller: lawFirmController,
            required: false,
          ),
        ],
      ],
    );
  }
}

class WizardPracticeAreasStep extends StatelessWidget {
  const WizardPracticeAreasStep({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Mutaxassislik yo\'nalishlari',
          subtitle: 'Bir nechta yo\'nalishni tanlashingiz mumkin.',
        ),
        const SizedBox(height: 24),
        ...WizardShared.practiceAreas.map(
          (area) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SelectableCard(
              title: area,
              selected: selected.contains(area),
              onTap: () => onToggle(area),
            ),
          ),
        ),
      ],
    );
  }
}

class WizardRegionStep extends StatelessWidget {
  const WizardRegionStep({
    super.key,
    required this.officeRegion,
    required this.officeDistrict,
    required this.onOfficeRegionChanged,
    required this.onOfficeDistrictChanged,
    required this.coverageOnline,
    required this.coverageOfficeOnly,
    required this.coverageAdditionalRegions,
    required this.coverageEntireUzbekistan,
    required this.additionalRegions,
    required this.onCoverageOnlineChanged,
    required this.onCoverageOfficeOnlyChanged,
    required this.onCoverageAdditionalRegionsChanged,
    required this.onCoverageEntireUzbekistanChanged,
    required this.onAdditionalRegionToggle,
  });

  final String? officeRegion;
  final String? officeDistrict;
  final ValueChanged<String?> onOfficeRegionChanged;
  final ValueChanged<String?> onOfficeDistrictChanged;
  final bool coverageOnline;
  final bool coverageOfficeOnly;
  final bool coverageAdditionalRegions;
  final bool coverageEntireUzbekistan;
  final Set<String> additionalRegions;
  final ValueChanged<bool> onCoverageOnlineChanged;
  final ValueChanged<bool> onCoverageOfficeOnlyChanged;
  final ValueChanged<bool> onCoverageAdditionalRegionsChanged;
  final ValueChanged<bool> onCoverageEntireUzbekistanChanged;
  final ValueChanged<String> onAdditionalRegionToggle;

  @override
  Widget build(BuildContext context) {
    final provinces = WizardRegionDistricts.provinces;
    final districts = WizardRegionDistricts.districtsFor(officeRegion);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Xizmat hududi',
          subtitle: 'Ofis manzili va xizmat ko\'rsatish hududini alohida belgilang.',
        ),
        const SizedBox(height: 24),
        const Text(
          'Asosiy ofis',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 12),
        WizardShared.premiumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WizardShared.blockLabel('Viloyat'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: officeRegion,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: HomeColors.cardSurface,
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Viloyatni tanlang'),
                items: provinces
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: onOfficeRegionChanged,
              ),
              const SizedBox(height: 16),
              WizardShared.blockLabel('Tuman'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: officeDistrict,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: HomeColors.cardSurface,
                  border: OutlineInputBorder(),
                ),
                hint: Text(
                  officeRegion == null
                      ? 'Avval viloyatni tanlang'
                      : 'Tumanni tanlang',
                ),
                items: districts
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: officeRegion == null ? null : onOfficeDistrictChanged,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Xizmat ko\'rsatish hududi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 12),
        _CoverageCheckbox(
          title: 'Online maslahat',
          value: coverageOnline,
          onChanged: onCoverageOnlineChanged,
        ),
        const SizedBox(height: 8),
        _CoverageCheckbox(
          title: 'Faqat ofis viloyatimda xizmat ko\'rsataman',
          value: coverageOfficeOnly,
          onChanged: onCoverageOfficeOnlyChanged,
        ),
        const SizedBox(height: 8),
        _CoverageCheckbox(
          title: 'Qo\'shimcha viloyatlarda xizmat ko\'rsataman',
          value: coverageAdditionalRegions,
          onChanged: coverageEntireUzbekistan
              ? null
              : onCoverageAdditionalRegionsChanged,
        ),
        if (coverageAdditionalRegions && !coverageEntireUzbekistan) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: provinces.map((province) {
              final selected = additionalRegions.contains(province);
              return FilterChip(
                label: Text(province),
                selected: selected,
                showCheckmark: true,
                selectedColor: HomeColors.burgundy.withValues(alpha: 0.12),
                checkmarkColor: HomeColors.burgundy,
                labelStyle: TextStyle(
                  color:
                      selected ? HomeColors.burgundy : HomeColors.subtitleText,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                side: BorderSide(
                  color: selected
                      ? HomeColors.burgundy
                      : HomeColors.burgundy.withValues(alpha: 0.12),
                ),
                onSelected: (_) => onAdditionalRegionToggle(province),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 8),
        _CoverageCheckbox(
          title: 'Butun O\'zbekiston bo\'yicha xizmat ko\'rsataman',
          value: coverageEntireUzbekistan,
          onChanged: (value) {
            onCoverageEntireUzbekistanChanged(value);
            if (value) {
              onCoverageAdditionalRegionsChanged(false);
            }
          },
        ),
      ],
    );
  }
}

class WizardLanguagesStep extends StatelessWidget {
  const WizardLanguagesStep({
    super.key,
    required this.selectedLanguages,
    required this.onLanguageToggle,
    required this.schedule,
    required this.onScheduleChanged,
  });

  final Set<String> selectedLanguages;
  final ValueChanged<String> onLanguageToggle;
  final List<WizardDaySchedule> schedule;
  final VoidCallback onScheduleChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Tilllar va ish vaqti',
          subtitle: 'Mijozlar qachon siz bilan bog\'lana olishini belgilang.',
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: WizardShared.languageOptions.map((lang) {
            final selected = selectedLanguages.contains(lang);
            return FilterChip(
              label: Text(lang),
              selected: selected,
              showCheckmark: true,
              selectedColor: HomeColors.burgundy.withValues(alpha: 0.12),
              checkmarkColor: HomeColors.burgundy,
              labelStyle: TextStyle(
                color: selected ? HomeColors.burgundy : HomeColors.subtitleText,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              side: BorderSide(
                color: selected
                    ? HomeColors.burgundy
                    : HomeColors.burgundy.withValues(alpha: 0.12),
              ),
              onSelected: (_) => onLanguageToggle(lang),
            );
          }).toList(),
        ),
        const SizedBox(height: 28),
        const Text(
          'Ish vaqti',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 12),
        ...schedule.map(
          (day) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: WizardShared.premiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          day.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: HomeColors.titleText,
                          ),
                        ),
                      ),
                      Switch(
                        value: day.enabled,
                        activeThumbColor: HomeColors.burgundy,
                        onChanged: (value) {
                          day.enabled = value;
                          onScheduleChanged();
                        },
                      ),
                    ],
                  ),
                  if (day.enabled) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeField(
                            label: 'Boshlanish',
                            value: day.start,
                            onChanged: (v) {
                              day.start = v;
                              onScheduleChanged();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TimeField(
                            label: 'Tugash',
                            value: day.end,
                            onChanged: (v) {
                              day.end = v;
                              onScheduleChanged();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class WizardDocumentsStep extends StatelessWidget {
  const WizardDocumentsStep({
    super.key,
    required this.documents,
    required this.onPickDocument,
  });

  final List<WizardDocumentUpload> documents;
  final ValueChanged<WizardDocumentUpload> onPickDocument;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Hujjatlar',
          subtitle: 'Tasdiqlovchi hujjatlarni yuklang.',
        ),
        const SizedBox(height: 24),
        ...documents.map(
          (doc) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GestureDetector(
              onTap: () => onPickDocument(doc),
              child: WizardShared.premiumCard(
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: HomeColors.burgundy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        doc.isUploaded
                            ? Icons.check_circle_rounded
                            : Icons.upload_file_rounded,
                        color: HomeColors.burgundy,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: HomeColors.titleText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            doc.isUploaded
                                ? doc.fileName ?? 'Yuklandi'
                                : 'Yuklash uchun bosing',
                            style: const TextStyle(
                              fontSize: 13,
                              color: HomeColors.subtitleText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: HomeColors.mutedText.withValues(alpha: 0.8),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class WizardSummaryStep extends StatelessWidget {
  const WizardSummaryStep({
    super.key,
    required this.summaryLines,
    required this.isLoading,
    required this.errorMessage,
    required this.onSubmit,
  });

  final List<String> summaryLines;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Hammasi tayyor!',
          subtitle: 'Ma\'lumotlaringizni tekshirib, administratorga yuboring.',
        ),
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: HomeColors.gold.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 56,
              color: HomeColors.burgundy,
            ),
          ),
        ),
        const SizedBox(height: 24),
        WizardShared.premiumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: summaryLines
                .map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                          color: HomeColors.burgundy,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            line,
                            style: const TextStyle(
                              fontSize: 14,
                              color: HomeColors.titleText,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 14),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 58,
          child: FilledButton(
            onPressed: isLoading ? null : onSubmit,
            style: FilledButton.styleFrom(
              backgroundColor: HomeColors.burgundy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Administratorga yuborish',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class WizardServicesStep extends StatelessWidget {
  const WizardServicesStep({
    super.key,
    required this.services,
    required this.onChanged,
  });

  final List<WizardServiceConfig> services;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        20,
        HomeLayout.screenPadding,
        120,
      ),
      children: [
        WizardShared.sectionTitle(
          'Xizmatlar va narxlar',
          subtitle: 'Har bir xizmat uchun alohida narx belgilang.',
        ),
        const SizedBox(height: 24),
        ...services.map(
          (service) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _ServicePricingCard(
              service: service,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _ServicePricingCard extends StatefulWidget {
  const _ServicePricingCard({
    required this.service,
    required this.onChanged,
  });

  final WizardServiceConfig service;
  final VoidCallback onChanged;

  @override
  State<_ServicePricingCard> createState() => _ServicePricingCardState();
}

class _ServicePricingCardState extends State<_ServicePricingCard> {
  late TextEditingController _priceController;
  late TextEditingController _freeMinutesController;

  WizardServiceConfig get service => widget.service;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(text: service.price);
    _freeMinutesController = TextEditingController(text: service.freeMinutes);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _freeMinutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WizardShared.premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(service.emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  service.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              Switch(
                value: service.enabled,
                activeThumbColor: HomeColors.burgundy,
                onChanged: (value) {
                  service.enabled = value;
                  widget.onChanged();
                  setState(() {});
                },
              ),
            ],
          ),
          if (service.enabled) ...[
            const SizedBox(height: 16),
            _SwitchTile(
              title: 'Birinchi maslahat bepul',
              value: service.firstConsultationFree,
              onChanged: (value) {
                service.firstConsultationFree = value;
                widget.onChanged();
                setState(() {});
              },
            ),
            if (service.firstConsultationFree) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _freeMinutesController,
                decoration: WizardShared.fieldDecoration(
                  label: 'Bepul maslahat vaqti',
                  suffixIcon: const Padding(
                    padding: EdgeInsets.only(top: 14, right: 12),
                    child: Text(
                      'daqiqa',
                      style: TextStyle(
                        color: HomeColors.subtitleText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) {
                  service.freeMinutes = value;
                  widget.onChanged();
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Birinchi maslahat bepul. Bepul daqiqadan keyin pullik tarif qo\'llaniladi.',
                style: TextStyle(
                  fontSize: 12,
                  color: HomeColors.subtitleText.withValues(alpha: 0.9),
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              decoration: WizardShared.fieldDecoration(
                label: 'Narx',
                suffixIcon: const Padding(
                  padding: EdgeInsets.only(top: 14, right: 12),
                  child: Text(
                    'UZS',
                    style: TextStyle(
                      color: HomeColors.subtitleText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) {
                service.price = value;
                widget.onChanged();
              },
            ),
            const SizedBox(height: 12),
            WizardShared.blockLabel('Hisoblash usuli'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: service.billing,
              decoration: const InputDecoration(
                filled: true,
                fillColor: HomeColors.cardSurface,
                border: OutlineInputBorder(),
              ),
              items: service.billingOptions
                  .map(
                    (item) => DropdownMenuItem(value: item, child: Text(item)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                service.billing = value;
                widget.onChanged();
                setState(() {});
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.required = true,
  }) : inputFormatters = null;

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardShared.blockLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: const TextStyle(
            color: HomeColors.titleText,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          decoration: const InputDecoration(
            filled: true,
            fillColor: HomeColors.cardSurface,
            border: OutlineInputBorder(),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: HomeColors.burgundy),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: HomeColors.burgundy, width: 1.5),
            ),
          ),
          validator: required
              ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '$label ni kiriting';
                  }
                  return null;
                }
              : null,
        ),
      ],
    );
  }
}

class _WorkTypeTile extends StatelessWidget {
  const _WorkTypeTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? HomeColors.burgundy.withValues(alpha: 0.06)
              : HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
          border: Border.all(
            color: selected
                ? HomeColors.burgundy
                : HomeColors.burgundy.withValues(alpha: 0.1),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: HomeColors.burgundy,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: HomeColors.subtitleText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: selected ? HomeColors.burgundy : HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
          border: Border.all(
            color: selected
                ? HomeColors.burgundy
                : HomeColors.burgundy.withValues(alpha: 0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? HomeColors.burgundy.withValues(alpha: 0.18)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : HomeColors.titleText,
                ),
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? HomeColors.gold : HomeColors.mutedText,
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverageCheckbox extends StatelessWidget {
  const _CoverageCheckbox({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return WizardShared.premiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: HomeColors.burgundy,
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: onChanged == null
                ? HomeColors.mutedText
                : HomeColors.titleText,
          ),
        ),
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return WizardShared.premiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: HomeColors.titleText,
          ),
        ),
        value: value,
        activeThumbColor: HomeColors.burgundy,
        onChanged: onChanged,
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value,
      decoration: WizardShared.fieldDecoration(label: label),
      onChanged: onChanged,
    );
  }
}
