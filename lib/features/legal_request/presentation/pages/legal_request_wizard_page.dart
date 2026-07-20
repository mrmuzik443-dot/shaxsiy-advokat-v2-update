import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/constants/legal_request_constants.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/wizard_region_districts.dart';
import 'package:uuid/uuid.dart';

/// The ordered steps that can appear inside the wizard. The public
/// (marketplace) flow uses every step; the private ("Advokatga ish topshirish")
/// flow reuses the same widgets but omits [location] and [budget].
enum _WizardStep { category, details, location, budget, preview }

/// Premium multi-step wizard for creating a legal request.
///
/// * Public / marketplace flow (default): category → details → location →
///   budget → preview. Creates a `legal_requests` document with status
///   `waiting_for_offers`.
/// * Private flow (when [targetLawyerId] is provided): reuses the exact same
///   widgets but only shows category → details → preview (no budget/location).
///   The request is sent to a single lawyer via the existing direct pipeline.
class LegalRequestWizardPage extends ConsumerStatefulWidget {
  const LegalRequestWizardPage({
    super.key,
    this.targetLawyerId,
    this.targetLawyerName,
    this.targetLawyerPhotoUrl,
  });

  final String? targetLawyerId;
  final String? targetLawyerName;
  final String? targetLawyerPhotoUrl;

  bool get isPrivate =>
      targetLawyerId != null && targetLawyerId!.trim().isNotEmpty;

  @override
  ConsumerState<LegalRequestWizardPage> createState() =>
      _LegalRequestWizardPageState();
}

class _LegalRequestWizardPageState
    extends ConsumerState<LegalRequestWizardPage> {
  static const _uuid = Uuid();
  static const _budgetPresets = <double>[500000, 1000000];

  final _pageController = PageController();
  final _titleController = TextEditingController();
  final _shortController = TextEditingController();
  final _detailedController = TextEditingController();
  final _budgetController = TextEditingController();

  late final List<_WizardStep> _steps;

  int _step = 0;

  bool get _isPrivate => widget.isPrivate;

  int get _stepCount => _steps.length;

  @override
  void initState() {
    super.initState();
    _steps = _isPrivate
        ? const [_WizardStep.category, _WizardStep.details, _WizardStep.preview]
        : const [
            _WizardStep.category,
            _WizardStep.details,
            _WizardStep.location,
            _WizardStep.budget,
            _WizardStep.preview,
          ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(legalRequestFormControllerProvider.notifier).reset(
            targetLawyerId: widget.targetLawyerId,
            targetLawyerName: widget.targetLawyerName,
            targetLawyerPhotoUrl: widget.targetLawyerPhotoUrl,
          );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _titleController.dispose();
    _shortController.dispose();
    _detailedController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _syncDescription() {
    final short = _shortController.text.trim();
    final detailed = _detailedController.text.trim();
    final combined =
        short.isEmpty ? detailed : '$short\n\n$detailed'.trim();
    ref
        .read(legalRequestFormControllerProvider.notifier)
        .updateDescription(combined);
  }

  bool _canAdvance(LegalRequestFormState state) {
    switch (_steps[_step]) {
      case _WizardStep.category:
        return state.category.trim().isNotEmpty;
      case _WizardStep.details:
        // Only "Batafsil tavsif" is required; sarlavha, qisqa tavsif and
        // attachments (fayl/rasm/ovoz) are optional.
        return _detailedController.text.trim().isNotEmpty;
      case _WizardStep.location:
        return state.region.trim().isNotEmpty &&
            state.district.trim().isNotEmpty &&
            state.meetingType.trim().isNotEmpty;
      case _WizardStep.budget:
        final budget =
            double.tryParse(state.budget.replaceAll(' ', '')) ?? 0;
        return budget > 0;
      case _WizardStep.preview:
        return true;
    }
  }

  void _next() {
    if (_step < _stepCount - 1) {
      setState(() => _step++);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: LegalRequestConstants.allowedExtensions,
      withData: true,
    );
    _addPicked(result);
  }

  Future<void> _pickPhotos() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: FileType.image,
      withData: true,
    );
    _addPicked(result);
  }

  void _addPicked(FilePickerResult? result) {
    if (result == null) return;
    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    for (final file in result.files) {
      final extension = _extensionOf(file.name);
      if (!LegalRequestConstants.allowedExtensions.contains(extension)) {
        continue;
      }
      controller.addAttachment(
        LegalRequestFileDraft(
          id: _uuid.v4(),
          name: file.name,
          mimeType: _mimeTypeFor(extension),
          extension: extension,
          localPath: file.path,
          bytes: file.bytes,
          fileSize: file.size,
        ),
      );
    }
  }

  Future<void> _publish() async {
    _syncDescription();
    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    try {
      final requestId = await controller.submit();
      if (!mounted || requestId == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isPrivate
                ? 'Murojaatingiz advokatga yuborildi.'
                : LegalRequestConstants.successMessage,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Both flows create the case immediately. Pop with `true` so the caller
      // sends the client to Kabinet → Faol, where the new case is already
      // visible (private status: "Taklif yuborildi", chat locked until the
      // selected lawyer accepts).
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
    }
  }

  String _labelFor(_WizardStep kind) {
    switch (kind) {
      case _WizardStep.category:
        return 'Soha';
      case _WizardStep.details:
        return 'Tafsilot';
      case _WizardStep.location:
        return 'Manzil';
      case _WizardStep.budget:
        return 'Byudjet';
      case _WizardStep.preview:
        return 'Ko\'rib chiqish';
    }
  }

  Widget _buildStep(_WizardStep kind, LegalRequestFormState state) {
    switch (kind) {
      case _WizardStep.category:
        return _CategoryStep(state: state);
      case _WizardStep.details:
        return _DetailsStep(
          state: state,
          titleController: _titleController,
          shortController: _shortController,
          detailedController: _detailedController,
          onChanged: () => setState(() {}),
          onSyncDescription: _syncDescription,
          onPickFiles: _pickFiles,
          onPickPhotos: _pickPhotos,
        );
      case _WizardStep.location:
        return _LocationStep(state: state);
      case _WizardStep.budget:
        return _BudgetStep(
          state: state,
          budgetController: _budgetController,
          presets: _budgetPresets,
        );
      case _WizardStep.preview:
        return _PreviewStep(
          state: state,
          detailedText: _detailedController.text,
          shortText: _shortController.text,
          isPrivate: _isPrivate,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(legalRequestFormControllerProvider);
    final isLast = _step == _stepCount - 1;
    final canAdvance = _canAdvance(state);

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: HomeColors.titleText,
          onPressed: state.isSubmitting ? null : _back,
        ),
        title: Text(
          _isPrivate ? 'Shaxsiy murojaat yuborish' : 'Yuridik ish e\'lon qilish',
          style: const TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          if (_isPrivate)
            _SelectedLawyerCard(
              name: widget.targetLawyerName ?? 'Advokat',
              photoUrl: widget.targetLawyerPhotoUrl,
            ),
          _StepProgress(
            step: _step,
            total: _stepCount,
            labels: _steps.map(_labelFor).toList(),
          ),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  state.errorMessage!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                ),
              ),
            ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final kind in _steps) _buildStep(kind, state),
              ],
            ),
          ),
          _BottomBar(
            isLast: isLast,
            isFirst: _step == 0,
            canAdvance: canAdvance,
            isSubmitting: state.isSubmitting,
            publishLabel: _isPrivate ? 'Advokatga yuborish' : 'E\'lon qilish',
            onBack: _back,
            onNext: _next,
            onPublish: _publish,
          ),
        ],
      ),
    );
  }

  static String _extensionOf(String name) {
    final index = name.lastIndexOf('.');
    if (index < 0) return '';
    return name.substring(index + 1).toLowerCase();
  }

  static String _mimeTypeFor(String extension) {
    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({
    required this.step,
    required this.total,
    required this.labels,
  });

  final int step;
  final int total;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(total, (index) {
              final active = index <= step;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: index == total - 1 ? 0 : 6),
                  height: 6,
                  decoration: BoxDecoration(
                    color: active
                        ? HomeColors.burgundy
                        : HomeColors.burgundy.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Text(
            '${step + 1}-qadam / $total  •  ${labels[step]}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: HomeColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13.5,
            color: HomeColors.mutedText,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),
        ...children,
      ],
    );
  }
}

class _CategoryStep extends ConsumerWidget {
  const _CategoryStep({required this.state});

  final LegalRequestFormState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    return _StepScaffold(
      title: 'Huquq sohasi',
      subtitle: 'Masalangiz qaysi yo\'nalishga tegishli ekanini tanlang.',
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: legalRequestCategories.map((category) {
            final selected = state.category == category;
            return GestureDetector(
              onTap: () => controller.selectCategory(category),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: selected
                      ? HomeColors.burgundy
                      : HomeColors.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? HomeColors.burgundy
                        : HomeColors.burgundy.withValues(alpha: 0.12),
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: HomeColors.burgundy.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) ...[
                      const Icon(Icons.check_rounded,
                          size: 17, color: Colors.white),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      category,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : HomeColors.titleText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _DetailsStep extends ConsumerWidget {
  const _DetailsStep({
    required this.state,
    required this.titleController,
    required this.shortController,
    required this.detailedController,
    required this.onChanged,
    required this.onSyncDescription,
    required this.onPickFiles,
    required this.onPickPhotos,
  });

  final LegalRequestFormState state;
  final TextEditingController titleController;
  final TextEditingController shortController;
  final TextEditingController detailedController;
  final VoidCallback onChanged;
  final VoidCallback onSyncDescription;
  final Future<void> Function() onPickFiles;
  final Future<void> Function() onPickPhotos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    return _StepScaffold(
      title: 'Masala tafsilotlari',
      subtitle: 'Masalangizni iloji boricha aniq va batafsil yozing.',
      children: [
        _FieldLabel('Sarlavha'),
        TextField(
          controller: titleController,
          onChanged: (value) {
            controller.updateTitle(value);
            onChanged();
          },
          decoration: _fieldDecoration('Masala sarlavhasi'),
        ),
        const SizedBox(height: 16),
        _FieldLabel('Qisqa tavsif'),
        TextField(
          controller: shortController,
          maxLines: 2,
          onChanged: (_) {
            onSyncDescription();
            onChanged();
          },
          decoration: _fieldDecoration('Bir-ikki jumlada mohiyati'),
        ),
        const SizedBox(height: 16),
        _FieldLabel('Batafsil tavsif'),
        TextField(
          controller: detailedController,
          maxLines: 6,
          onChanged: (_) {
            onSyncDescription();
            onChanged();
          },
          decoration: _fieldDecoration('Vaziyatni batafsil bayon qiling'),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _AttachButton(
                icon: Icons.attach_file_rounded,
                label: 'Fayl',
                onTap: onPickFiles,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AttachButton(
                icon: Icons.image_outlined,
                label: 'Rasm',
                onTap: onPickPhotos,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AttachButton(
                icon: Icons.mic_none_rounded,
                label: 'Ovoz',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Ushbu funksiya keyingi yangilanishda qo\'shiladi.',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        if (state.attachments.isNotEmpty) ...[
          const SizedBox(height: 16),
          ...state.attachments.map(
            (attachment) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: HomeColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    attachment.isImage
                        ? Icons.image_outlined
                        : Icons.description_outlined,
                    color: HomeColors.burgundy,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attachment.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          CabinetFormatters.formatFileSize(
                            attachment.fileSize,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: HomeColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      controller.removeAttachment(attachment.id);
                      onChanged();
                    },
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LocationStep extends ConsumerWidget {
  const _LocationStep({required this.state});

  final LegalRequestFormState state;

  static const _meetingOptions = <_MeetingOption>[
    _MeetingOption('online', 'Online', Icons.videocam_outlined),
    _MeetingOption('offline', 'Offline', Icons.location_on_outlined),
    _MeetingOption('both', 'Ikkalasi', Icons.sync_alt_rounded),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    final provinces = WizardRegionDistricts.provinces;
    final districts = WizardRegionDistricts.districtsFor(
      state.region.isEmpty ? null : state.region,
    );
    final regionValue = provinces.contains(state.region) ? state.region : null;
    final districtValue =
        districts.contains(state.district) ? state.district : null;

    return _StepScaffold(
      title: 'Manzil va uchrashuv',
      subtitle: 'Qayerda ekaningiz va qanday ko\'rishmoqchi ekaningizni belgilang.',
      children: [
        _FieldLabel('Viloyat'),
        DropdownButtonFormField<String>(
          initialValue: regionValue,
          isExpanded: true,
          decoration: _fieldDecoration('Viloyatni tanlang'),
          items: provinces
              .map((region) =>
                  DropdownMenuItem(value: region, child: Text(region)))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              controller.updateRegion(value);
              controller.updateDistrict('');
            }
          },
        ),
        const SizedBox(height: 16),
        _FieldLabel('Tuman'),
        DropdownButtonFormField<String>(
          initialValue: districtValue,
          isExpanded: true,
          decoration: _fieldDecoration(
            regionValue == null ? 'Avval viloyatni tanlang' : 'Tumanni tanlang',
          ),
          items: districts
              .map((district) =>
                  DropdownMenuItem(value: district, child: Text(district)))
              .toList(),
          onChanged: regionValue == null
              ? null
              : (value) {
                  if (value != null) controller.updateDistrict(value);
                },
        ),
        const SizedBox(height: 20),
        _FieldLabel('Uchrashuv turi'),
        Row(
          children: _meetingOptions.map((option) {
            final selected = state.meetingType == option.value;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: option == _meetingOptions.last ? 0 : 10,
                ),
                child: GestureDetector(
                  onTap: () => controller.updateMeetingType(option.value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: selected
                          ? HomeColors.burgundy.withValues(alpha: 0.08)
                          : HomeColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? HomeColors.burgundy
                            : HomeColors.burgundy.withValues(alpha: 0.12),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          option.icon,
                          color: selected
                              ? HomeColors.burgundy
                              : HomeColors.mutedText,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          option.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? HomeColors.burgundy
                                : HomeColors.titleText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BudgetStep extends ConsumerWidget {
  const _BudgetStep({
    required this.state,
    required this.budgetController,
    required this.presets,
  });

  final LegalRequestFormState state;
  final TextEditingController budgetController;
  final List<double> presets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    final currentBudget = double.tryParse(state.budget.replaceAll(' ', ''));

    return _StepScaffold(
      title: 'Byudjet',
      subtitle: 'Ushbu masala uchun to\'lamoqchi bo\'lgan taxminiy summani kiriting.',
      children: [
        Row(
          children: presets.map((preset) {
            final selected = currentBudget == preset;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: preset == presets.last ? 0 : 10,
                ),
                child: GestureDetector(
                  onTap: () {
                    final text = preset.toStringAsFixed(0);
                    budgetController.text = text;
                    controller.updateBudget(text);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? HomeColors.burgundy
                          : HomeColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? HomeColors.burgundy
                            : HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      '${_thousands(preset)} so\'m',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color:
                            selected ? Colors.white : HomeColors.titleText,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        _FieldLabel('Boshqa summa'),
        TextField(
          controller: budgetController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: controller.updateBudget,
          decoration: _fieldDecoration('Summani kiriting (so\'m)').copyWith(
            suffixText: 'so\'m',
          ),
        ),
        if (currentBudget != null && currentBudget > 0) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HomeColors.burgundy.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.payments_outlined,
                    color: HomeColors.burgundy),
                const SizedBox(width: 10),
                Text(
                  '${_thousands(currentBudget)} so\'m',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.burgundy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PreviewStep extends StatelessWidget {
  const _PreviewStep({
    required this.state,
    required this.detailedText,
    required this.shortText,
    this.isPrivate = false,
  });

  final LegalRequestFormState state;
  final String detailedText;
  final String shortText;
  final bool isPrivate;

  @override
  Widget build(BuildContext context) {
    final budget = double.tryParse(state.budget.replaceAll(' ', '')) ?? 0;
    return _StepScaffold(
      title: 'Ko\'rib chiqish',
      subtitle: isPrivate
          ? 'Ma\'lumotlarni tekshiring va advokatga yuboring.'
          : 'Ma\'lumotlarni tekshiring va e\'lon qiling.',
      children: [
        _PreviewCard(
          rows: [
            _PreviewRow('Huquq sohasi', state.category),
            if (state.title.trim().isNotEmpty)
              _PreviewRow('Sarlavha', state.title),
            if (shortText.trim().isNotEmpty)
              _PreviewRow('Qisqa tavsif', shortText.trim()),
            _PreviewRow('Batafsil tavsif', detailedText.trim()),
            _PreviewRow(
              'Biriktirilgan fayllar',
              state.attachments.isEmpty
                  ? 'Yo\'q'
                  : '${state.attachments.length} ta',
            ),
          ],
        ),
        if (!isPrivate) ...[
          const SizedBox(height: 12),
          _PreviewCard(
            rows: [
              _PreviewRow('Viloyat', state.region),
              _PreviewRow('Tuman', state.district),
              _PreviewRow('Uchrashuv', _meetingLabel(state.meetingType)),
            ],
          ),
          const SizedBox(height: 12),
          _PreviewCard(
            rows: [
              _PreviewRow('Byudjet', '${_thousands(budget)} so\'m'),
            ],
          ),
        ],
      ],
    );
  }

  static String _meetingLabel(String value) {
    switch (value) {
      case 'online':
        return 'Online';
      case 'offline':
        return 'Offline';
      case 'both':
        return 'Online / Offline';
      default:
        return '-';
    }
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.rows});

  final List<_PreviewRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 20,
                color: HomeColors.burgundy.withValues(alpha: 0.08),
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: HomeColors.mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: HomeColors.titleText,
            ),
          ),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.isLast,
    required this.isFirst,
    required this.canAdvance,
    required this.isSubmitting,
    required this.publishLabel,
    required this.onBack,
    required this.onNext,
    required this.onPublish,
  });

  final bool isLast;
  final bool isFirst;
  final bool canAdvance;
  final bool isSubmitting;
  final String publishLabel;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(
          children: [
            if (!isFirst) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: isSubmitting ? null : onBack,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HomeColors.burgundy,
                    minimumSize: const Size(0, 54),
                    side: BorderSide(
                      color: HomeColors.burgundy.withValues(alpha: 0.35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Orqaga',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: isFirst ? 1 : 2,
              child: FilledButton(
                onPressed: isSubmitting || !canAdvance
                    ? null
                    : (isLast ? onPublish : onNext),
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.burgundy,
                  disabledBackgroundColor:
                      HomeColors.mutedText.withValues(alpha: 0.25),
                  minimumSize: const Size(0, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isLast ? publishLabel : 'Keyingisi',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedLawyerCard extends StatelessWidget {
  const _SelectedLawyerCard({required this.name, required this.photoUrl});

  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border:
              Border.all(color: HomeColors.burgundy.withValues(alpha: 0.10)),
          boxShadow: [
            BoxShadow(
              color: HomeColors.burgundy.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: HomeColors.burgundy.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                image: hasPhoto
                    ? DecorationImage(
                        image: NetworkImage(photoUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: hasPhoto
                  ? null
                  : const Icon(
                      Icons.person_rounded,
                      color: HomeColors.burgundy,
                      size: 26,
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Faqat ushbu advokatga yuboriladi',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.burgundy,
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

class _AttachButton extends StatelessWidget {
  const _AttachButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.12)),
        ),
        child: Column(
          children: [
            Icon(icon, color: HomeColors.burgundy, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: HomeColors.titleText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: HomeColors.titleText,
        ),
      ),
    );
  }
}

class _MeetingOption {
  const _MeetingOption(this.value, this.label, this.icon);

  final String value;
  final String label;
  final IconData icon;
}

InputDecoration _fieldDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: HomeColors.mutedText, fontSize: 14),
    filled: true,
    fillColor: HomeColors.cardSurface,
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: HomeColors.burgundy.withValues(alpha: 0.10)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: HomeColors.burgundy, width: 1.4),
    ),
  );
}

String _thousands(double value) {
  final digits = value.toStringAsFixed(0);
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
