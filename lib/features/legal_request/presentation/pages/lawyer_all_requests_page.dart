import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/legal_request_detail_page.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/lawyer_legal_request_provider.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/widgets/legal_request_card.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

/// Full list of incoming/new legal requests for the lawyer ("Barchasi").
class LawyerAllRequestsPage extends ConsumerWidget {
  const LawyerAllRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(lawyerLegalRequestRepositoryProvider);

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Yangi murojaatlar',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: StreamBuilder<List<LegalRequest>>(
        stream: repository.watchPendingRequests(),
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomeColors.burgundy,
              ),
            );
          }

          final requests = snapshot.data ?? const [];

          if (requests.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 48,
                      color: HomeColors.mutedText,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Hozircha yangi murojaatlar mavjud emas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final request = requests[index];
              return LegalRequestCard(
                request: request,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LegalRequestDetailPage(request: request),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
