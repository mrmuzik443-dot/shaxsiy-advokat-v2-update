import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/providers/cabinet_providers.dart';
import 'package:shaxsiy_advokat_v2/features/rating/presentation/providers/rating_providers.dart';

class CaseRatingPage extends ConsumerStatefulWidget {
  const CaseRatingPage({
    super.key,
    required this.caseId,
  });

  final String caseId;

  @override
  ConsumerState<CaseRatingPage> createState() => _CaseRatingPageState();
}

class _CaseRatingPageState extends ConsumerState<CaseRatingPage> {
  final _reviewController = TextEditingController();
  int _selectedStars = 0;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submit({
    required String lawyerId,
    required String clientId,
  }) async {
    if (_selectedStars < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Iltimos, 1 dan 5 gacha baho tanlang.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ref.read(ratingRepositoryProvider).submitRating(
            caseId: widget.caseId,
            lawyerId: lawyerId,
            clientId: clientId,
            stars: _selectedStars,
            review: _reviewController.text,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Baho muvaffaqiyatli yuborildi'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final caseStream =
        ref.read(cabinetRepositoryProvider).watchCase(widget.caseId);
    final hasRatingStream =
        ref.read(ratingRepositoryProvider).watchHasRatingForCase(widget.caseId);
    final clientId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Advokatni baholash',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: StreamBuilder(
        stream: caseStream,
        builder: (context, caseSnapshot) {
          if (caseSnapshot.connectionState == ConnectionState.waiting &&
              !caseSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomeColors.burgundy,
              ),
            );
          }

          final legalCase = caseSnapshot.data;
          if (legalCase == null) {
            return const Center(
              child: Text(
                'Ish topilmadi.',
                style: TextStyle(color: HomeColors.mutedText),
              ),
            );
          }

          if (clientId != legalCase.clientId) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Faqat mijoz baho bera oladi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.mutedText,
                  ),
                ),
              ),
            );
          }

          return StreamBuilder<bool>(
            stream: hasRatingStream,
            builder: (context, ratingSnapshot) {
              if (ratingSnapshot.connectionState == ConnectionState.waiting &&
                  !ratingSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: HomeColors.burgundy,
                  ),
                );
              }

              if (ratingSnapshot.data == true) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Siz ushbu ish uchun allaqachon baho bergansiz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.mutedText,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: HomeColors.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          legalCase.caseNumber,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: HomeColors.mutedText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          legalCase.lawyerName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: HomeColors.titleText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Ish yakunlandi. Advokat ishini qanday baholaysiz?',
                          style: TextStyle(
                            fontSize: 14,
                            color: HomeColors.mutedText,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Baho',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1;
                      final isSelected = starValue <= _selectedStars;
                      return IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => setState(() => _selectedStars = starValue),
                        icon: Icon(
                          isSelected
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: HomeColors.gold,
                          size: 36,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Fikr (ixtiyoriy)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _reviewController,
                    enabled: !_isSubmitting,
                    minLines: 4,
                    maxLines: 6,
                    decoration: InputDecoration(
                      hintText: 'Tajribangiz haqida yozing...',
                      filled: true,
                      fillColor: HomeColors.cardSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => _submit(
                              lawyerId: legalCase.lawyerId,
                              clientId: legalCase.clientId,
                            ),
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeColors.burgundy,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Yuborish'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
