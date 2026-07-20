import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/constants/legal_request_constants.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:uuid/uuid.dart';

class LegalRequestFormPage extends ConsumerStatefulWidget {
  const LegalRequestFormPage({
    super.key,
    this.targetLawyerId,
    this.targetLawyerName,
    this.targetLawyerPhotoUrl,
  });

  final String? targetLawyerId;
  final String? targetLawyerName;
  final String? targetLawyerPhotoUrl;

  bool get isDirect =>
      targetLawyerId != null && targetLawyerId!.trim().isNotEmpty;

  @override
  ConsumerState<LegalRequestFormPage> createState() =>
      _LegalRequestFormPageState();
}

class _LegalRequestFormPageState extends ConsumerState<LegalRequestFormPage> {
  static const _uuid = Uuid();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _budgetController;
  late final TextEditingController _districtController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _budgetController = TextEditingController();
    _districtController = TextEditingController();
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
    _titleController.dispose();
    _descriptionController.dispose();
    _budgetController.dispose();
    _districtController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: LegalRequestConstants.allowedExtensions,
      withData: true,
    );
    if (result == null) return;

    final controller = ref.read(legalRequestFormControllerProvider.notifier);
    for (final file in result.files) {
      final extension = _extensionOf(file.name);
      if (!_isAllowedExtension(extension)) continue;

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

  Future<void> _submit() async {
    final controller = ref.read(legalRequestFormControllerProvider.notifier);

    try {
      await controller.submit();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isDirect
                ? LegalRequestConstants.directSuccessMessage
                : LegalRequestConstants.successMessage,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(legalRequestFormControllerProvider);
    final controller = ref.read(legalRequestFormControllerProvider.notifier);

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: Text(
          widget.isDirect
              ? LegalRequestConstants.directFormTitle
              : LegalRequestConstants.formTitle,
          style: const TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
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
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.isDirect) ...[
                  _DirectLawyerCard(
                    name: widget.targetLawyerName ?? 'Advokat',
                    photoUrl: widget.targetLawyerPhotoUrl,
                  ),
                  const SizedBox(height: 20),
                ],
                const Text(
                  'Mutaxassislik',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 8),
                ...legalRequestCategories.map((category) {
                  final selected = state.category == category;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: selected
                          ? HomeColors.burgundy.withValues(alpha: 0.08)
                          : HomeColors.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => controller.selectCategory(category),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? HomeColors.burgundy
                                  : HomeColors.burgundy
                                      .withValues(alpha: 0.12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  category,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? HomeColors.burgundy
                                        : HomeColors.titleText,
                                  ),
                                ),
                              ),
                              if (selected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: HomeColors.burgundy,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                TextField(
                  controller: _titleController,
                  onChanged: controller.updateTitle,
                  decoration: _decoration('Sarlavha'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  onChanged: controller.updateDescription,
                  maxLines: 5,
                  decoration: _decoration('Tavsif'),
                ),
                if (!widget.isDirect) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _budgetController,
                    onChanged: controller.updateBudget,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _decoration('Byudjet (so\'m) *'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: state.region.isEmpty ? null : state.region,
                    decoration: _decoration('Viloyat *'),
                    items: LawyerFilterOptions.regions
                        .where((region) =>
                            region != LawyerFilterOptions.allRegions)
                        .map(
                          (region) => DropdownMenuItem(
                            value: region,
                            child: Text(region),
                          ),
                        )
                        .toList(),
                    onChanged: state.isSubmitting
                        ? null
                        : (value) {
                            if (value != null) {
                              controller.updateRegion(value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _districtController,
                    onChanged: controller.updateDistrict,
                    decoration: _decoration('Tuman *'),
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Hujjatlar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: state.isSubmitting ? null : _pickFiles,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Fayl yuklash'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HomeColors.burgundy,
                    side: BorderSide(
                      color: HomeColors.burgundy.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'PDF, DOC, DOCX, PNG, JPG',
                  style: TextStyle(fontSize: 12, color: HomeColors.mutedText),
                ),
                const SizedBox(height: 16),
                if (state.attachments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: HomeColors.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Hozircha fayl biriktirilmagan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: HomeColors.mutedText),
                    ),
                  )
                else
                  ...state.attachments.map((attachment) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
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
                            onPressed: state.isSubmitting
                                ? null
                                : () => controller.removeAttachment(
                                      attachment.id,
                                    ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                onPressed: state.isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.burgundy,
                  disabledBackgroundColor:
                      HomeColors.mutedText.withValues(alpha: 0.25),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: state.isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.isDirect
                            ? 'Advokatga ish topshirish'
                            : 'Ish e\'lon qilish',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label) {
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

  static String _extensionOf(String name) {
    final index = name.lastIndexOf('.');
    if (index < 0) return '';
    return name.substring(index + 1).toLowerCase();
  }

  static bool _isAllowedExtension(String extension) {
    return LegalRequestConstants.allowedExtensions.contains(extension);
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

class _DirectLawyerCard extends StatelessWidget {
  const _DirectLawyerCard({
    required this.name,
    this.photoUrl,
  });

  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: HomeColors.burgundy.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: HomeColors.avatarBackground,
            backgroundImage: (photoUrl ?? '').isNotEmpty
                ? NetworkImage(photoUrl!)
                : null,
            child: (photoUrl ?? '').isEmpty
                ? const Icon(
                    Icons.person_rounded,
                    color: HomeColors.burgundy,
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Faqat ushbu advokatga yuboriladi',
                  style: TextStyle(
                    fontSize: 12,
                    color: HomeColors.burgundy.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
