import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_entry.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/constants/payment_status.dart';
import 'package:shaxsiy_advokat_v2/features/payment/data/models/case_payment.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/pages/payment_page.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/providers/payment_providers.dart';

class CasePaymentTab extends ConsumerStatefulWidget {
  const CasePaymentTab({
    super.key,
    required this.legalCase,
  });

  final LegalCase legalCase;

  @override
  ConsumerState<CasePaymentTab> createState() => _CasePaymentTabState();
}

class _CasePaymentTabState extends ConsumerState<CasePaymentTab> {
  bool _isProcessing = false;

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  bool get _isLawyer => _currentUserId == widget.legalCase.lawyerId;

  bool get _isClient => _currentUserId == widget.legalCase.clientId;

  Future<void> _requestPayment() async {
    final services =
        await ref.read(lawyerOwnServicesProvider(widget.legalCase.lawyerId).future);
    if (!mounted) return;

    final result = await showModalBottomSheet<_PaymentRequestResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaymentRequestSheet(services: services),
    );
    if (result == null || !mounted) return;

    setState(() => _isProcessing = true);

    try {
      await ref.read(casePaymentRepositoryProvider).requestPayment(
            caseId: widget.legalCase.id,
            lawyerId: widget.legalCase.lawyerId,
            clientId: widget.legalCase.clientId,
            amount: result.amount,
            caseNumber: widget.legalCase.caseNumber,
            serviceId: result.serviceId,
            serviceName: result.serviceName,
            comment: result.comment,
          );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('To\'lov talab qilinmadi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _openPaymentPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentPage(caseId: widget.legalCase.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final legalCase = widget.legalCase;
    final paymentsAsync = ref.watch(casePaymentsStreamProvider(legalCase.id));
    final payments = paymentsAsync.asData?.value ?? const <CasePayment>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _PaymentSummaryCard(
          legalCase: legalCase,
          isLawyer: _isLawyer,
          isClient: _isClient,
          isProcessing: _isProcessing,
          onRequestPayment: _isLawyer ? _requestPayment : null,
          onPay: _isClient ? _openPaymentPage : null,
        ),
        const SizedBox(height: 16),
        const Text(
          'To\'lovlar tarixi',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 10),
        if (payments.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: HomeColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
            ),
            child: const Text(
              'To\'lovlar tarixi bo\'sh.',
              style: TextStyle(
                fontSize: 13,
                color: HomeColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        else
          ...payments.map((payment) => _PaymentHistoryTile(payment: payment)),
      ],
    );
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  const _PaymentSummaryCard({
    required this.legalCase,
    required this.isLawyer,
    required this.isClient,
    required this.isProcessing,
    required this.onRequestPayment,
    required this.onPay,
  });

  final LegalCase legalCase;
  final bool isLawyer;
  final bool isClient;
  final bool isProcessing;
  final VoidCallback? onRequestPayment;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final agreed = legalCase.agreedAmount;
    final paid = legalCase.paidAmount;
    final remaining = legalCase.remainingAmount;
    final statusColor = _statusColor(legalCase.paymentStatus);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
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
          Row(
            children: [
              const Text(
                'To\'lov ma\'lumotlari',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.titleText,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel(legalCase.paymentStatus),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _AmountRow(label: 'Kelishilgan summa', value: agreed),
          const SizedBox(height: 10),
          _AmountRow(label: 'To\'langan', value: paid),
          const SizedBox(height: 10),
          _AmountRow(
            label: 'Qoldiq',
            value: remaining,
            highlight: true,
          ),
          if (isLawyer && onRequestPayment != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isProcessing ? null : onRequestPayment,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.burgundy,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        legalCase.paymentStatus == PaymentStatus.pending
                            ? 'To\'lov talab qilish'
                            : 'Yangi to\'lov talab qilish',
                      ),
              ),
            ),
          ],
          if (isClient &&
              onPay != null &&
              remaining > 0 &&
              legalCase.paymentStatus != PaymentStatus.pending) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPay,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.burgundy,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('To\'lov qilish'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Color _statusColor(String status) {
    switch (status) {
      case PaymentStatus.paid:
        return const Color(0xFF2E7D32);
      case PaymentStatus.requested:
        return const Color(0xFFEF9A00);
      case PaymentStatus.pending:
      default:
        return HomeColors.mutedText;
    }
  }

  static String _statusLabel(String status) {
    switch (status) {
      case PaymentStatus.paid:
        return 'To\'landi';
      case PaymentStatus.requested:
        return 'To\'lov kutilmoqda';
      case PaymentStatus.pending:
      default:
        return 'Talab qilinmagan';
    }
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final double value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: HomeColors.mutedText,
          ),
        ),
        const Spacer(),
        Text(
          CabinetFormatters.formatAmount(value),
          style: TextStyle(
            fontSize: highlight ? 16 : 14,
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
            color: highlight ? HomeColors.burgundy : HomeColors.titleText,
          ),
        ),
      ],
    );
  }
}

class _PaymentHistoryTile extends StatelessWidget {
  const _PaymentHistoryTile({required this.payment});

  final CasePayment payment;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(payment.status);
    final subtitleParts = <String>[
      if (payment.serviceName.trim().isNotEmpty)
        payment.serviceName.trim()
      else
        _methodLabel(payment.method),
      if (payment.createdAt != null)
        CabinetFormatters.formatDate(payment.createdAt!),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.receipt_long_rounded,
              color: statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CabinetFormatters.formatAmount(payment.amount),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitleParts.join('  •  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                  ),
                ),
                if (payment.comment.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    payment.comment.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: HomeColors.mutedText,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              PaymentStatus.labelFor(payment.status),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Color _statusColor(String status) {
    switch (status) {
      case PaymentStatus.paid:
      case PaymentStatus.completed:
        return const Color(0xFF2E7D32);
      case PaymentStatus.cancelled:
      case PaymentStatus.rejected:
        return const Color(0xFFC62828);
      case PaymentStatus.refunded:
        return const Color(0xFF1565C0);
      case PaymentStatus.requested:
      case PaymentStatus.pending:
      default:
        return const Color(0xFFEF9A00);
    }
  }

  static String _methodLabel(String method) {
    switch (method.toLowerCase()) {
      case 'humo':
        return 'Humo';
      case 'uzcard':
        return 'Uzcard';
      case 'click':
        return 'Click';
      case 'balance':
      case 'internal':
        return 'Ichki balans';
      default:
        return method.isEmpty ? 'To\'lov' : method;
    }
  }
}

class _PaymentRequestResult {
  const _PaymentRequestResult({
    required this.serviceId,
    required this.serviceName,
    required this.amount,
    required this.comment,
  });

  final String serviceId;
  final String serviceName;
  final double amount;
  final String comment;
}

class _PaymentRequestSheet extends StatefulWidget {
  const _PaymentRequestSheet({required this.services});

  final List<LawyerServiceEntry> services;

  @override
  State<_PaymentRequestSheet> createState() => _PaymentRequestSheetState();
}

class _PaymentRequestSheetState extends State<_PaymentRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _commentController = TextEditingController();
  LawyerServiceEntry? _selectedService;

  @override
  void dispose() {
    _amountController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    final amount =
        double.tryParse(_amountController.text.replaceAll(' ', '')) ?? 0;
    Navigator.of(context).pop(
      _PaymentRequestResult(
        serviceId: _selectedService?.serviceId ?? '',
        serviceName: _selectedService?.title ?? '',
        amount: amount,
        comment: _commentController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: HomeColors.navInactive.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Yangi to\'lov talab qilish',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Xizmat turi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<LawyerServiceEntry>(
                  initialValue: _selectedService,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Xizmatni tanlang',
                    filled: true,
                    fillColor: HomeColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: HomeColors.burgundy),
                    ),
                  ),
                  items: widget.services
                      .map(
                        (service) => DropdownMenuItem(
                          value: service,
                          child: Text(
                            service.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _selectedService = value),
                  validator: (_) {
                    if (widget.services.isNotEmpty && _selectedService == null) {
                      return 'Xizmat turini tanlang';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'To\'lov summasi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    hintText: 'Masalan: 500000',
                    suffixText: 'so\'m',
                    filled: true,
                    fillColor: HomeColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: HomeColors.burgundy),
                    ),
                  ),
                  validator: (value) {
                    final parsed =
                        double.tryParse((value ?? '').replaceAll(' ', ''));
                    if (parsed == null || parsed <= 0) {
                      return 'To\'g\'ri summa kiriting';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Izoh (ixtiyoriy)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _commentController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Masalan: Dastlabki to\'lov, Davlat boji...',
                    filled: true,
                    fillColor: HomeColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: HomeColors.burgundy.withValues(alpha: 0.12),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: HomeColors.burgundy),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: HomeLayout.aiButtonHeight + 6,
                  child: FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeColors.burgundy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(HomeLayout.buttonRadius),
                      ),
                    ),
                    child: const Text(
                      'Talab qilish',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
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
