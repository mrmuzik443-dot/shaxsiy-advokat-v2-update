import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_profile_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/providers/lawyers_directory_provider.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_list_card.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/models/lawyer.dart';

/// Lets the client resend an existing (declined) private request to a new
/// lawyer. Reuses the shared lawyer directory data and card widget; the
/// already-declined lawyer(s) are excluded and the SAME request document is
/// re-targeted (no new request is created).
class ReassignLawyerPage extends ConsumerStatefulWidget {
  const ReassignLawyerPage({super.key, required this.legalCase});

  final LegalCase legalCase;

  @override
  ConsumerState<ReassignLawyerPage> createState() => _ReassignLawyerPageState();
}

class _ReassignLawyerPageState extends ConsumerState<ReassignLawyerPage> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Lawyer> _visibleLawyers(List<Lawyer> masterList) {
    final rejected = widget.legalCase.rejectedLawyerIds.toSet();
    final query = _query.trim().toLowerCase();

    final filtered = masterList.where((lawyer) {
      if (rejected.contains(lawyer.id)) return false;
      if (query.isEmpty) return true;
      final haystack = [
        lawyer.fullName,
        lawyer.specialization,
        lawyer.locationLabel,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();

    filtered.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    return filtered;
  }

  void _openProfile(Lawyer lawyer) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LawyerProfilePage(lawyerId: lawyer.id),
      ),
    );
  }

  Future<void> _assign(Lawyer lawyer) async {
    if (_isSubmitting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Advokatga yuborish'),
          content: Text(
            '${lawyer.fullName} advokatiga xuddi shu murojaatni '
            'yubormoqchimisiz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: HomeColors.burgundy,
              ),
              child: const Text('Yuborish'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(legalRequestServiceProvider).resendToLawyer(
            requestId: widget.legalCase.id,
            clientId: widget.legalCase.clientId,
            clientName: widget.legalCase.clientName,
            title: widget.legalCase.title,
            lawyerId: lawyer.id,
            lawyerName: lawyer.fullName,
            lawyerPhoto: lawyer.photoUrl,
          );

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Murojaat ${lawyer.fullName} advokatiga yuborildi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('AuthException: ', '')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final directoryState = ref.watch(lawyersDirectoryControllerProvider);
    final lawyers = _visibleLawyers(directoryState.masterList);
    final isLoading =
        directoryState.isLoading && directoryState.masterList.isEmpty;

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Boshqa advokat tanlash',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: _InfoBanner(title: widget.legalCase.title),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Advokat qidirish...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: HomeColors.cardSurface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${lawyers.length} ta advokat',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: HomeColors.mutedText,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: _buildBody(isLoading: isLoading, lawyers: lawyers),
          ),
        ],
      ),
    );
  }

  Widget _buildBody({required bool isLoading, required List<Lawyer> lawyers}) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: HomeColors.burgundy,
        ),
      );
    }

    if (lawyers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Mos advokat topilmadi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: HomeColors.mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return AbsorbPointer(
      absorbing: _isSubmitting,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: lawyers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final lawyer = lawyers[index];
          return LawyerListCard(
            lawyer: lawyer,
            onViewProfile: () => _openProfile(lawyer),
            onAssignWork: () => _assign(lawyer),
          );
        },
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEF6C00).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFEF6C00).withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: Color(0xFFEF6C00),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isNotEmpty ? title : 'Murojaatingiz',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Xuddi shu murojaat yangi advokatga yuboriladi. '
                  'Ma\'lumotlarni qayta kiritish shart emas.',
                  style: TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                    height: 1.35,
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
