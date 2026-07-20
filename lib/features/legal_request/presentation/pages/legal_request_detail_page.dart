import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/lawyer_legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/presentation/utils/relative_time_formatter.dart';
import 'package:url_launcher/url_launcher.dart';

class LegalRequestDetailPage extends ConsumerStatefulWidget {
  const LegalRequestDetailPage({
    super.key,
    required this.request,
  });

  final LegalRequest request;

  @override
  ConsumerState<LegalRequestDetailPage> createState() =>
      _LegalRequestDetailPageState();
}

class _LegalRequestDetailPageState
    extends ConsumerState<LegalRequestDetailPage> {
  final _lawyerRepository = FirestoreLawyerRepository();
  bool _isProcessing = false;

  Future<void> _accept() async {
    await _processRequest(accept: true);
  }

  Future<void> _reject() async {
    await _processRequest(accept: false);
  }

  Future<void> _processRequest({required bool accept}) async {
    if (_isProcessing) return;

    final lawyerId = FirebaseAuth.instance.currentUser?.uid;
    if (lawyerId == null) return;

    setState(() => _isProcessing = true);

    try {
      final repository = ref.read(lawyerLegalRequestRepositoryProvider);
      if (accept) {
        final profile = await _lawyerRepository.getLawyerProfile(lawyerId);
        final lawyerName = profile?.fullName.trim().isNotEmpty == true
            ? profile!.fullName
            : 'Advokat';

        await repository.acceptRequest(
          requestId: widget.request.id,
          lawyerId: lawyerId,
          lawyerName: lawyerName,
        );
      } else {
        await repository.rejectRequest(
          requestId: widget.request.id,
          lawyerId: lawyerId,
        );
      }

      if (!mounted) return;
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
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _openFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Murojaat tafsilotlari',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(HomeLayout.screenPadding),
              children: [
                _DetailSection(
                  label: 'Kategoriya',
                  child: Text(
                    request.category,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.burgundy,
                    ),
                  ),
                ),
                _DetailSection(
                  label: 'Sarlavha',
                  child: Text(
                    request.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: HomeColors.titleText,
                      height: 1.3,
                    ),
                  ),
                ),
                _DetailSection(
                  label: 'Tavsif',
                  child: Text(
                    request.description,
                    style: const TextStyle(
                      fontSize: 15,
                      color: HomeColors.subtitleText,
                      height: 1.45,
                    ),
                  ),
                ),
                _DetailSection(
                  label: 'Mijoz',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.clientName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.titleText,
                        ),
                      ),
                      if (request.clientPhone.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          request.clientPhone,
                          style: const TextStyle(
                            fontSize: 13,
                            color: HomeColors.mutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _DetailSection(
                  label: 'Yaratilgan vaqt',
                  child: Text(
                    request.createdAt == null
                        ? formatRelativeTime(request.createdAt)
                        : '${formatRelativeTime(request.createdAt)} · ${CabinetFormatters.formatDateTime(request.createdAt!)}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: HomeColors.mutedText,
                    ),
                  ),
                ),
                _DetailSection(
                  label: 'Hujjatlar',
                  child: request.files.isEmpty
                      ? const Text(
                          'Hujjat biriktirilmagan.',
                          style: TextStyle(
                            fontSize: 14,
                            color: HomeColors.mutedText,
                          ),
                        )
                      : Column(
                          children: [
                            for (final file in request.files)
                              Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: HomeColors.cardSurface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 2,
                                  ),
                                  leading: Icon(
                                    Icons.description_outlined,
                                    color: HomeColors.burgundy
                                        .withValues(alpha: 0.85),
                                  ),
                                  title: Text(
                                    file.fileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    CabinetFormatters.formatFileSize(
                                      file.fileSize,
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: file.downloadUrl.isNotEmpty
                                      ? IconButton(
                                          onPressed: () =>
                                              _openFile(file.downloadUrl),
                                          icon: const Icon(
                                            Icons.open_in_new_rounded,
                                            size: 20,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isProcessing ? null : _reject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(
                          color: Colors.red.shade700.withValues(alpha: 0.35),
                        ),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Rad etish'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _isProcessing ? null : _accept,
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeColors.burgundy,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Qabul qilish'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: HomeColors.mutedText,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
