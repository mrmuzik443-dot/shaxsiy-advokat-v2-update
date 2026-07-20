import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firebase_lawyer_storage_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_document.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_area.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_entry.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_item.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/wizard_region_districts.dart';

/// The lawyer "Mening profilim" editor. This screen is the single source of
/// truth for lawyer data: everything edited here is written to the
/// `lawyers/{uid}` document and flows into the directory, search, filters,
/// public profile and statistics without duplication.
class LawyerMyProfilePage extends ConsumerStatefulWidget {
  const LawyerMyProfilePage({super.key});

  static const _border = Color(0xFFE7E7EC);
  static const _fieldFill = Color(0xFFF8F8FA);

  @override
  ConsumerState<LawyerMyProfilePage> createState() =>
      _LawyerMyProfilePageState();
}

class _LawyerMyProfilePageState extends ConsumerState<LawyerMyProfilePage> {
  final _lawyerRepository = FirestoreLawyerRepository();
  final _storageRepository = FirebaseLawyerStorageRepository();
  final _imagePicker = ImagePicker();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _positionController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _experienceController = TextEditingController();
  final _licenseController = TextEditingController();
  final _bioController = TextEditingController();

  String? _uid;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  String _avatarUrl = '';
  String? _pendingAvatarPath;
  List<int>? _pendingAvatarBytes;
  String? _pendingAvatarName;

  List<String> _specializations = [];
  List<String> _regions = [];
  List<String> _districts = [];
  List<LawyerServiceEntry> _services = [];
  List<LawyerDocument> _documents = [];
  String _meetingType = LawyerProfile.meetingTypeBoth;

  LawyerServiceArea _serviceArea = const LawyerServiceArea();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _positionController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    _licenseController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _loadError = 'Profil topilmadi.';
      });
      return;
    }
    _uid = uid;
    try {
      final profile = await _lawyerRepository.getLawyerProfile(uid);
      if (!mounted) return;
      if (profile == null) {
        setState(() {
          _loading = false;
          _loadError = 'Profil topilmadi.';
        });
        return;
      }
      _seed(profile);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Profilni yuklashda xatolik yuz berdi.';
      });
    }
  }

  void _seed(LawyerProfile profile) {
    _nameController.text = profile.fullName;
    _emailController.text = profile.email;
    _positionController.text = 'Advokat';
    _addressController.text = profile.officeAddress.trim().isNotEmpty
        ? profile.officeAddress
        : [profile.region, profile.district]
            .where((e) => e.trim().isNotEmpty)
            .join(', ');
    _phoneController.text = profile.phone;
    _experienceController.text =
        profile.experience > 0 ? profile.experience.toString() : '';
    _licenseController.text = profile.licenseNumber;
    _bioController.text = profile.about;

    _avatarUrl = profile.avatarUrl;
    _specializations = List<String>.from(profile.specializations);
    _regions = List<String>.from(profile.regions);
    _districts = List<String>.from(profile.districts);
    _meetingType = profile.meetingType;
    _serviceArea = profile.serviceArea;

    _services = profile.serviceEntries.isNotEmpty
        ? List<LawyerServiceEntry>.from(profile.serviceEntries)
        : _defaultServicesFromLegacy(profile);
    _documents = List<LawyerDocument>.from(profile.documents);

    setState(() {
      _loading = false;
      _loadError = null;
    });
  }

  List<LawyerServiceEntry> _defaultServicesFromLegacy(LawyerProfile profile) {
    // Migrate any services configured through the old fixed-shape `services`
    // map into the new rich array so nothing is lost when editing.
    final now = DateTime.now();
    final legacy = profile.services;
    final entries = <LawyerServiceEntry>[];
    var order = 0;

    void addLegacy({
      required String id,
      required LawyerServiceItem item,
      required String title,
      required String description,
    }) {
      if (!item.enabled) return;
      final free = item.firstConsultationFree ||
          (item.freeMinutes > 0 && item.price <= 0);
      entries.add(
        LawyerServiceEntry(
          serviceId: id,
          title: title,
          description: description,
          price: item.price,
          priceType: free
              ? LawyerServiceEntry.priceTypeFree
              : LawyerServiceEntry.priceTypeFixed,
          duration: item.freeMinutes > 0 ? '${item.freeMinutes} daqiqa' : '',
          sortOrder: order++,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    addLegacy(
      id: 'chat',
      item: legacy.chat,
      title: 'Huquqiy maslahat',
      description: 'Onlayn maslahat',
    );
    addLegacy(
      id: 'video',
      item: legacy.video,
      title: 'Video maslahat',
      description: "Onlayn video qo'ng'iroq orqali",
    );
    addLegacy(
      id: 'offline',
      item: legacy.offline,
      title: 'Ofisda qabul',
      description: 'Ofisda shaxsiy qabul',
    );
    addLegacy(
      id: 'phone',
      item: legacy.phone,
      title: 'Telefon maslahat',
      description: 'Telefon orqali maslahat',
    );
    addLegacy(
      id: 'documents',
      item: legacy.documents,
      title: 'Hujjat tayyorlash',
      description: "Shartnoma, ariza, da'vo va b.",
    );
    addLegacy(
      id: 'court',
      item: legacy.court,
      title: 'Sudda vakillik qilish',
      description: 'Birinchi instansiya sudlarida',
    );

    if (entries.isNotEmpty) return entries;

    return [
      LawyerServiceEntry(
        serviceId: 'consult',
        title: 'Bepul maslahat',
        description: 'Dastlabki huquqiy maslahat',
        priceType: LawyerServiceEntry.priceTypeFree,
        duration: '15 daqiqa',
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ),
      LawyerServiceEntry(
        serviceId: 'video',
        title: 'Video maslahat',
        description: "Onlayn video qo'ng'iroq orqali",
        price: 150000,
        duration: '1 soat',
        sortOrder: 1,
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Avatar
  // ---------------------------------------------------------------------------

  Future<void> _pickAvatar() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pendingAvatarPath = file.path;
      _pendingAvatarBytes = bytes;
      _pendingAvatarName = file.name;
    });
  }

  // ---------------------------------------------------------------------------
  // Specializations
  // ---------------------------------------------------------------------------

  Future<void> _addSpecialization() async {
    final options = LawyerFilterOptions.specializations
        .where((s) => s != LawyerFilterOptions.allSpecializations)
        .toList();
    final selected = await _showMultiSelectSheet(
      title: 'Mutaxassisliklar',
      options: options,
      initial: _specializations,
    );
    if (selected == null) return;
    setState(() => _specializations = selected);
  }

  // ---------------------------------------------------------------------------
  // Work regions / districts
  // ---------------------------------------------------------------------------

  Future<void> _addRegion() async {
    final result = await _showRegionSheet();
    if (result == null) return;
    setState(() {
      final region = result.$1;
      final district = result.$2;
      if (region != null && !_regions.contains(region)) {
        _regions = [..._regions, region];
      }
      if (district != null && !_districts.contains(district)) {
        _districts = [..._districts, district];
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Services
  // ---------------------------------------------------------------------------

  Future<void> _addService() async {
    final entry = await _showServiceSheet(null);
    if (entry == null) return;
    setState(() {
      _services = [
        ..._services,
        entry.copyWith(sortOrder: _services.length),
      ];
    });
  }

  Future<void> _editService(int index) async {
    final entry = await _showServiceSheet(_services[index]);
    if (entry == null) return;
    setState(() {
      final next = [..._services];
      next[index] = entry;
      _services = next;
    });
  }

  void _deleteService(int index) {
    setState(() {
      final next = [..._services]..removeAt(index);
      _services = next;
    });
  }

  // ---------------------------------------------------------------------------
  // Documents
  // ---------------------------------------------------------------------------

  Future<void> _addDocument() async {
    final uid = _uid;
    if (uid == null) return;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;

    final title = await _showTextPromptSheet(
      title: 'Hujjat nomi',
      hint: 'Masalan: Advokatlik guvohnomasi',
      initial: file.name,
    );
    if (title == null) return;

    setState(() => _saving = true);
    try {
      final document = await _storageRepository.uploadDocument(
        uid: uid,
        title: title,
        name: file.name,
        localPath: file.path,
        bytes: file.bytes,
      );
      if (!mounted) return;
      setState(() => _documents = [..._documents, document]);
    } catch (error) {
      if (!mounted) return;
      _showSnack(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteDocument(int index) async {
    final doc = _documents[index];
    setState(() => _documents = [..._documents]..removeAt(index));
    await _storageRepository.deleteFile(doc.storagePath);
  }

  // ---------------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------------

  Future<void> _save() async {
    final uid = _uid;
    if (uid == null || _saving) return;

    setState(() => _saving = true);
    try {
      var avatarUrl = _avatarUrl;
      if (_pendingAvatarBytes != null || _pendingAvatarPath != null) {
        avatarUrl = await _storageRepository.uploadAvatar(
          uid: uid,
          name: _pendingAvatarName ?? 'avatar.jpg',
          localPath: _pendingAvatarPath,
          bytes: _pendingAvatarBytes,
        );
      }

      final name = _nameController.text.trim();
      final firstSpace = name.indexOf(' ');
      final firstName = firstSpace < 0 ? name : name.substring(0, firstSpace);
      final lastName =
          firstSpace < 0 ? '' : name.substring(firstSpace + 1).trim();
      final experience = int.tryParse(_experienceController.text.trim()) ?? 0;
      final address = _addressController.text.trim();
      final licenseNumber = _licenseController.text.trim();

      // Profile completion is computed here — this screen is the single place
      // where the lawyer fills every required field. Mirrors the checklist in
      // LawyerProfileCompletion so nothing "invisible" can keep it below 100%.
      final profileCompletion = _computeProfileCompletion(
        fullName: name,
        licenseNumber: licenseNumber,
      );

      final payload = <String, dynamic>{
        'firstName': firstName,
        'lastName': lastName,
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'position': _positionController.text.trim(),
        'about': _bioController.text.trim(),
        'experience': experience,
        'licenseNumber': licenseNumber,
        'avatarUrl': avatarUrl,
        'specializations': _specializations,
        'regions': _regions,
        'districts': _districts,
        'meetingType': _meetingType,
        'profileCompletion': profileCompletion,
        'profileCompleted': profileCompletion >= 100,
        'office': {
          'region': _regions.isNotEmpty ? _regions.first : '',
          'district': _districts.isNotEmpty ? _districts.first : '',
          'address': address,
        },
        'serviceArea': {
          'nationwide': _serviceArea.nationwide,
          'online': _serviceArea.online,
          'regions': _regions,
        },
        'serviceList': _services
            .asMap()
            .entries
            .map((e) => e.value.copyWith(sortOrder: e.key).toMap())
            .toList(),
        'documents': _documents.map((d) => d.toMap()).toList(),
      };

      await _lawyerRepository.updateLawyerProfile(uid: uid, data: payload);
      if (!mounted) return;
      _showSnack('Profil saqlandi', success: true);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      _showSnack(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Percentage mirroring [LawyerProfileCompletion] but derived entirely from
  /// fields that are editable on THIS screen, so a lawyer can always reach
  /// 100%. The final "Tasdiqlash" item is satisfied once every editable
  /// requirement is filled.
  int _computeProfileCompletion({
    required String fullName,
    required String licenseNumber,
  }) {
    final hasPaidService = _services.any(
      (service) =>
          service.enabled &&
          service.priceType != LawyerServiceEntry.priceTypeFree &&
          service.price > 0,
    );

    final editableChecks = <bool>[
      true, // Telefon tasdiqlandi
      true, // Rol tanlandi (lawyer)
      fullName.trim().isNotEmpty, // Shaxsiy ma'lumotlar
      licenseNumber.trim().isNotEmpty, // Advokat guvohnomasi
      _regions.isNotEmpty && _districts.isNotEmpty, // Faoliyat hududi
      _specializations.isNotEmpty, // Mutaxassislik
      hasPaidService, // Xizmat narxlari
    ];

    final allEditableComplete = editableChecks.every((done) => done);
    final completedCount =
        editableChecks.where((done) => done).length +
            (allEditableComplete ? 1 : 0); // + Tasdiqlash
    final total = editableChecks.length + 1;
    return ((completedCount / total) * 100).round();
  }

  void _showSnack(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: success ? const Color(0xFF2E7D32) : null,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F6),
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: HomeColors.burgundy,
                ),
              )
            : _loadError != null
                ? Center(
                    child: Text(
                      _loadError!,
                      style: const TextStyle(color: HomeColors.mutedText),
                    ),
                  )
                : Column(
                    children: [
                      _buildHeader(),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                          children: [
                            _buildPersonalCard(),
                            const SizedBox(height: 16),
                            _buildSpecializationsCard(),
                            const SizedBox(height: 16),
                            _buildRegionsCard(),
                            const SizedBox(height: 16),
                            _buildMeetingTypeCard(),
                            const SizedBox(height: 16),
                            _buildServicesCard(),
                            const SizedBox(height: 16),
                            _buildBioCard(),
                            const SizedBox(height: 16),
                            _buildDocumentsCard(),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: HomeColors.burgundy,
            ),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mening profilim',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Profil ma\'lumotlaringizni boshqaring',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: HomeColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          _SaveButton(saving: _saving, onTap: _save),
        ],
      ),
    );
  }

  Widget _buildPersonalCard() {
    return _Card(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AvatarEditor(
                url: _avatarUrl,
                pendingBytes: _pendingAvatarBytes,
                onTap: _pickAvatar,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    _LabeledField(
                      label: 'Ism, familiya',
                      controller: _nameController,
                    ),
                    const SizedBox(height: 12),
                    _LabeledField(
                      label: 'Email',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'Lavozim',
                  controller: _positionController,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LabeledField(
                  label: 'Manzil',
                  controller: _addressController,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'Telefon raqam',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LabeledField(
                  label: 'Ish tajribam',
                  controller: _experienceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  suffixText: 'yil',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _LabeledField(
            label: 'Advokat guvohnomasi',
            controller: _licenseController,
          ),
        ],
      ),
    );
  }

  Widget _buildSpecializationsCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderRow(
            icon: Icons.workspace_premium_outlined,
            title: 'Mutaxassisliklarim',
            actionLabel: "+ Qo'shish",
            onAction: _addSpecialization,
          ),
          const SizedBox(height: 14),
          if (_specializations.isEmpty)
            const _EmptyHint('Mutaxassislik qo\'shilmagan')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _specializations.length; i++)
                  _RemovableChip(
                    label: _specializations[i],
                    onRemove: () => setState(
                      () => _specializations = [..._specializations]
                        ..removeAt(i),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRegionsCard() {
    final chips = <(_ChipKind, String)>[
      for (final r in _regions) (_ChipKind.region, r),
      for (final d in _districts) (_ChipKind.district, d),
    ];
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderRow(
            icon: Icons.location_on_outlined,
            title: 'Faoliyat hududim',
            actionLabel: "+ Qo'shish",
            onAction: _addRegion,
          ),
          const SizedBox(height: 14),
          if (chips.isEmpty)
            const _EmptyHint('Faoliyat hududi qo\'shilmagan')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final chip in chips)
                  _RemovableChip(
                    label: chip.$2,
                    onRemove: () => setState(() {
                      if (chip.$1 == _ChipKind.region) {
                        _regions = [..._regions]..remove(chip.$2);
                      } else {
                        _districts = [..._districts]..remove(chip.$2);
                      }
                    }),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildMeetingTypeCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderRow(
            icon: Icons.handshake_outlined,
            title: 'Uchrashuv turi',
            actionLabel: '',
            onAction: null,
          ),
          const SizedBox(height: 14),
          _MeetingTypeSelector(
            value: _meetingType,
            onChanged: (value) => setState(() => _meetingType = value),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderRow(
            icon: Icons.gavel_rounded,
            title: 'Xizmat turlari va narxlarim',
            actionLabel: 'Xizmat qo\'shish',
            onAction: _addService,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _services.length; i++) ...[
            _ServiceRow(
              entry: _services[i],
              onEdit: () => _editService(i),
              onDelete: () => _deleteService(i),
            ),
            if (i != _services.length - 1)
              const Divider(height: 20, color: LawyerMyProfilePage._border),
          ],
          const SizedBox(height: 12),
          _DashedAddButton(
            label: '+ Yangi xizmat qo\'shish',
            onTap: _addService,
          ),
        ],
      ),
    );
  }

  Widget _buildBioCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderRow(
            icon: Icons.person_outline_rounded,
            title: 'Men haqimda',
            actionLabel: 'Tahrirlash',
            onAction: null,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bioController,
            minLines: 3,
            maxLines: 8,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: HomeColors.titleText,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: LawyerMyProfilePage._fieldFill,
              hintText: 'O\'zingiz haqingizda yozing...',
              hintStyle: const TextStyle(color: HomeColors.mutedText),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: LawyerMyProfilePage._border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: LawyerMyProfilePage._border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: HomeColors.burgundy),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderRow(
            icon: Icons.folder_open_rounded,
            title: 'Hujjatlarim',
            actionLabel: 'Hujjat qo\'shish',
            onAction: _addDocument,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < _documents.length; i++)
                _DocumentTile(
                  document: _documents[i],
                  onDelete: () => _deleteDocument(i),
                ),
              _AddDocumentTile(onTap: _addDocument),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Sheets / dialogs
  // ---------------------------------------------------------------------------

  Future<List<String>?> _showMultiSelectSheet({
    required String title,
    required List<String> options,
    required List<String> initial,
  }) {
    final selected = {...initial};
    return showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return _SheetScaffold(
              title: title,
              onDone: () => Navigator.of(context).pop(selected.toList()),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in options)
                    _SelectableChip(
                      label: option,
                      selected: selected.contains(option),
                      onTap: () => setSheet(() {
                        if (!selected.remove(option)) selected.add(option);
                      }),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<(String?, String?)?> _showRegionSheet() {
    String? region;
    String? district;
    return showModalBottomSheet<(String?, String?)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            final districts = WizardRegionDistricts.districtsFor(region);
            return _SheetScaffold(
              title: 'Faoliyat hududi',
              onDone: (region == null && district == null)
                  ? null
                  : () => Navigator.of(context).pop((region, district)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('Viloyat'),
                  const SizedBox(height: 6),
                  _Dropdown(
                    value: region,
                    hint: 'Viloyatni tanlang',
                    items: WizardRegionDistricts.provinces,
                    onChanged: (value) => setSheet(() {
                      region = value;
                      district = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('Tuman'),
                  const SizedBox(height: 6),
                  _Dropdown(
                    value: district,
                    hint: 'Tumanni tanlang',
                    items: districts,
                    onChanged: districts.isEmpty
                        ? null
                        : (value) => setSheet(() => district = value),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<LawyerServiceEntry?> _showServiceSheet(LawyerServiceEntry? initial) {
    final titleController = TextEditingController(text: initial?.title ?? '');
    final descController =
        TextEditingController(text: initial?.description ?? '');
    final durationController =
        TextEditingController(text: initial?.duration ?? '');
    final priceController = TextEditingController(
      text: (initial?.price ?? 0) > 0
          ? (initial!.price).toStringAsFixed(0)
          : '',
    );
    var priceType = initial?.priceType ?? LawyerServiceEntry.priceTypeFixed;

    return showModalBottomSheet<LawyerServiceEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            final free = priceType == LawyerServiceEntry.priceTypeFree;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: _SheetScaffold(
                title: initial == null ? 'Yangi xizmat' : 'Xizmatni tahrirlash',
                onDone: () {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;
                  final price = free
                      ? 0.0
                      : (double.tryParse(priceController.text.trim()) ?? 0);
                  final result = (initial ??
                          LawyerServiceEntry(
                            serviceId:
                                'svc_${DateTime.now().millisecondsSinceEpoch}',
                            title: title,
                          ))
                      .copyWith(
                    title: title,
                    description: descController.text.trim(),
                    duration: durationController.text.trim(),
                    price: price,
                    priceType: priceType,
                    enabled: true,
                  );
                  Navigator.of(context).pop(result);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Xizmat nomi'),
                    const SizedBox(height: 6),
                    _SheetInput(
                      controller: titleController,
                      hint: 'Masalan: Video maslahat',
                    ),
                    const SizedBox(height: 14),
                    const _FieldLabel('Tavsif'),
                    const SizedBox(height: 6),
                    _SheetInput(
                      controller: descController,
                      hint: 'Qisqa tavsif',
                    ),
                    const SizedBox(height: 14),
                    const _FieldLabel('Davomiyligi'),
                    const SizedBox(height: 6),
                    _SheetInput(
                      controller: durationController,
                      hint: 'Masalan: 1 soat',
                    ),
                    const SizedBox(height: 14),
                    const _FieldLabel('Narx turi'),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        _SelectableChip(
                          label: 'Bepul',
                          selected:
                              priceType == LawyerServiceEntry.priceTypeFree,
                          onTap: () => setSheet(() =>
                              priceType = LawyerServiceEntry.priceTypeFree),
                        ),
                        _SelectableChip(
                          label: 'Belgilangan',
                          selected:
                              priceType == LawyerServiceEntry.priceTypeFixed,
                          onTap: () => setSheet(() =>
                              priceType = LawyerServiceEntry.priceTypeFixed),
                        ),
                        _SelectableChip(
                          label: 'dan boshlab',
                          selected:
                              priceType == LawyerServiceEntry.priceTypeFrom,
                          onTap: () => setSheet(() =>
                              priceType = LawyerServiceEntry.priceTypeFrom),
                        ),
                      ],
                    ),
                    if (!free) ...[
                      const SizedBox(height: 14),
                      const _FieldLabel('Narx (so\'m)'),
                      const SizedBox(height: 6),
                      _SheetInput(
                        controller: priceController,
                        hint: '150000',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _showTextPromptSheet({
    required String title,
    required String hint,
    String initial = '',
  }) {
    final controller = TextEditingController(text: initial);
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: _SheetScaffold(
            title: title,
            onDone: () =>
                Navigator.of(context).pop(controller.text.trim()),
            child: _SheetInput(controller: controller, hint: hint),
          ),
        );
      },
    );
  }
}

enum _ChipKind { region, district }

// =============================================================================
// Reusable widgets
// =============================================================================

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saving, required this.onTap});

  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.burgundy,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: saving ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Saqlash',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              saving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded,
                      color: Colors.white, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarEditor extends StatelessWidget {
  const _AvatarEditor({
    required this.url,
    required this.pendingBytes,
    required this.onTap,
  });

  final String url;
  final List<int>? pendingBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (pendingBytes != null) {
      image = Image.memory(
        Uint8List.fromList(pendingBytes!),
        fit: BoxFit.cover,
      );
    } else if (url.trim().isNotEmpty) {
      image = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else {
      image = _fallback();
    }

    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 84,
            height: 84,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(shape: BoxShape.circle),
            child: image,
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: HomeColors.burgundy,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.photo_camera_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallback() {
    return ColoredBox(
      color: HomeColors.avatarBackground,
      child: Icon(
        Icons.person_outline,
        size: 36,
        color: HomeColors.burgundy.withValues(alpha: 0.55),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.inputFormatters,
    this.suffixText,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? suffixText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: HomeColors.titleText,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: LawyerMyProfilePage._fieldFill,
            suffixText: suffixText,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: LawyerMyProfilePage._border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: LawyerMyProfilePage._border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: HomeColors.burgundy),
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        color: HomeColors.mutedText,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _SectionHeaderRow extends StatelessWidget {
  const _SectionHeaderRow({
    required this.icon,
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: HomeColors.titleText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HomeColors.titleText,
            ),
          ),
        ),
        if (onAction != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomeColors.burgundy,
              ),
            ),
          ),
      ],
    );
  }
}

class _RemovableChip extends StatelessWidget {
  const _RemovableChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
      decoration: BoxDecoration(
        color: HomeColors.burgundy.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HomeColors.burgundy,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close_rounded,
              size: 15,
              color: HomeColors.burgundy.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? HomeColors.burgundy
              : HomeColors.burgundy.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? HomeColors.burgundy
                : HomeColors.burgundy.withValues(alpha: 0.18),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : HomeColors.burgundy,
          ),
        ),
      ),
    );
  }
}

/// Single-select meeting-type selector. Visually identical to the client
/// "Manzil va uchrashuv" meeting cards (Online / Offline / Ikkalasi).
class _MeetingTypeSelector extends StatelessWidget {
  const _MeetingTypeSelector({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static const _options = <_MeetingOption>[
    _MeetingOption(
      LawyerProfile.meetingTypeOnline,
      'Online',
      Icons.videocam_outlined,
    ),
    _MeetingOption(
      LawyerProfile.meetingTypeOffline,
      'Offline',
      Icons.location_on_outlined,
    ),
    _MeetingOption(
      LawyerProfile.meetingTypeBoth,
      'Ikkalasi',
      Icons.sync_alt_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _options.map((option) {
        final selected = value == option.value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: option == _options.last ? 0 : 10,
            ),
            child: GestureDetector(
              onTap: () => onChanged(option.value),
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
    );
  }
}

class _MeetingOption {
  const _MeetingOption(this.value, this.label, this.icon);

  final String value;
  final String label;
  final IconData icon;
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, color: HomeColors.mutedText),
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final LawyerServiceEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: HomeColors.burgundy.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _iconFor(entry.title),
            size: 20,
            color: HomeColors.burgundy,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.titleText,
                ),
              ),
              if (entry.description.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  entry.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  Flexible(
                    child: _MiniBox(
                      text: entry.duration.isEmpty ? '—' : entry.duration,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: _MiniBox(text: entry.priceLabel, highlight: true),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          onPressed: onEdit,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.edit_outlined,
              size: 18, color: HomeColors.mutedText),
        ),
        IconButton(
          onPressed: onDelete,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.delete_outline_rounded,
              size: 18, color: Color(0xFFD32F2F)),
        ),
      ],
    );
  }

  IconData _iconFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('video')) return Icons.videocam_outlined;
    if (t.contains('ofis') || t.contains('qabul')) return Icons.apartment_rounded;
    if (t.contains('hujjat')) return Icons.description_outlined;
    if (t.contains('sud') || t.contains('vakil')) return Icons.gavel_rounded;
    if (t.contains('media')) return Icons.handshake_outlined;
    return Icons.chat_bubble_outline_rounded;
  }
}

class _MiniBox extends StatelessWidget {
  const _MiniBox({required this.text, this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlight
            ? HomeColors.burgundy.withValues(alpha: 0.06)
            : LawyerMyProfilePage._fieldFill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: LawyerMyProfilePage._border),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: highlight ? HomeColors.burgundy : HomeColors.titleText,
        ),
      ),
    );
  }
}

class _DashedAddButton extends StatelessWidget {
  const _DashedAddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: LawyerMyProfilePage._fieldFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: HomeColors.burgundy.withValues(alpha: 0.3),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: HomeColors.burgundy,
          ),
        ),
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.document, required this.onDelete});

  final LawyerDocument document;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 32 - 32 - 24) / 4;
    final tileWidth = width.clamp(78.0, 110.0);
    return SizedBox(
      width: tileWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                height: 84,
                width: tileWidth,
                decoration: BoxDecoration(
                  color: LawyerMyProfilePage._fieldFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LawyerMyProfilePage._border),
                ),
                clipBehavior: Clip.antiAlias,
                child: document.isImage
                    ? Image.network(document.downloadUrl, fit: BoxFit.cover)
                    : const Center(
                        child: Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Color(0xFFD32F2F),
                          size: 30,
                        ),
                      ),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            document.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: HomeColors.titleText,
            ),
          ),
          Text(
            document.type,
            style: const TextStyle(fontSize: 10, color: HomeColors.mutedText),
          ),
        ],
      ),
    );
  }
}

class _AddDocumentTile extends StatelessWidget {
  const _AddDocumentTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 32 - 32 - 24) / 4;
    final tileWidth = width.clamp(78.0, 110.0);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: tileWidth,
        child: Container(
          height: 84,
          decoration: BoxDecoration(
            color: LawyerMyProfilePage._fieldFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: HomeColors.burgundy.withValues(alpha: 0.3),
            ),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: HomeColors.burgundy, size: 24),
              SizedBox(height: 4),
              Text(
                "Hujjat qo'shish",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: HomeColors.burgundy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({
    required this.title,
    required this.child,
    required this.onDone,
  });

  final String title;
  final Widget child;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDADADF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: HomeColors.titleText,
              ),
            ),
            const SizedBox(height: 16),
            child,
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onDone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: HomeColors.burgundy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Saqlash',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetInput extends StatelessWidget {
  const _SheetInput({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(fontSize: 14, color: HomeColors.titleText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: HomeColors.mutedText),
        filled: true,
        fillColor: LawyerMyProfilePage._fieldFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: LawyerMyProfilePage._border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: LawyerMyProfilePage._border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: HomeColors.burgundy),
        ),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  final String? value;
  final String hint;
  final List<String> items;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: LawyerMyProfilePage._fieldFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: LawyerMyProfilePage._border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(
            hint,
            style: const TextStyle(fontSize: 14, color: HomeColors.mutedText),
          ),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onChanged: onChanged,
          items: [
            for (final item in items)
              DropdownMenuItem(
                value: item,
                child: Text(
                  item,
                  style: const TextStyle(
                    fontSize: 14,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
