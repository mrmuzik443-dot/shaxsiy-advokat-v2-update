import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/constants/case_status.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/data/models/legal_case.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/providers/cabinet_providers.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/utils/cabinet_formatters.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/pages/payment_success_page.dart';
import 'package:shaxsiy_advokat_v2/features/payment/presentation/providers/payment_providers.dart';

class _PaymentMethodOption {
  const _PaymentMethodOption({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
  });

  final String id;
  final String name;
  final String subtitle;
  final String badge;
  final Color badgeColor;
}

const _paymentMethods = <_PaymentMethodOption>[
  _PaymentMethodOption(
    id: 'humo',
    name: 'Humo karta',
    subtitle: 'Humo tizimidagi karta orqali',
    badge: 'HUMO',
    badgeColor: Color(0xFF0B7A4B),
  ),
  _PaymentMethodOption(
    id: 'uzcard',
    name: 'Uzcard',
    subtitle: 'Uzcard tizimidagi karta orqali',
    badge: 'UZCARD',
    badgeColor: Color(0xFF1565C0),
  ),
  _PaymentMethodOption(
    id: 'click',
    name: 'Click',
    subtitle: 'Hisob raqami yoki karta orqali',
    badge: 'Click',
    badgeColor: Color(0xFF1E88E5),
  ),
  _PaymentMethodOption(
    id: 'balance',
    name: 'Hisobdan to\'lash',
    subtitle: 'Shaxsiy balans orqali',
    badge: 'BAL',
    badgeColor: Color(0xFF6B0F1D),
  ),
];

class PaymentPage extends ConsumerStatefulWidget {
  const PaymentPage({super.key, required this.caseId});

  final String caseId;

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  final _customAmountController = TextEditingController();
  double? _selectedPreset;
  bool _useCustomAmount = false;
  String _selectedMethodId = _paymentMethods.first.id;
  bool _isProcessing = false;
  bool _initializedPreset = false;

  @override
  void dispose() {
    _customAmountController.dispose();
    super.dispose();
  }

  List<double> _presetsFor(double remaining) {
    if (remaining <= 0) return const [];
    double roundTo(double value) {
      const step = 10000;
      final rounded = (value / step).round() * step;
      return rounded <= 0 ? value : rounded.toDouble();
    }

    final presets = <double>{
      roundTo(remaining * 0.4),
      roundTo(remaining * 0.7),
      remaining,
    }.where((value) => value > 0 && value <= remaining).toList()
      ..sort();
    return presets;
  }

  double get _effectiveAmount {
    if (_useCustomAmount) {
      final raw = _customAmountController.text.replaceAll(' ', '');
      return double.tryParse(raw) ?? 0;
    }
    return _selectedPreset ?? 0;
  }

  Future<void> _submitPayment(LegalCase legalCase) async {
    final amount = _effectiveAmount;
    if (amount <= 0) {
      _showError('To\'lov summasini kiriting.');
      return;
    }

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null || currentUserId != legalCase.clientId) {
      _showError('To\'lovni faqat mijoz amalga oshira oladi.');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      await ref.read(casePaymentRepositoryProvider).submitClientPayment(
            caseId: legalCase.id,
            clientId: legalCase.clientId,
            lawyerId: legalCase.lawyerId,
            amount: amount,
            method: _selectedMethodId,
            caseNumber: legalCase.caseNumber,
          );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PaymentSuccessPage(
            amount: amount,
            caseTitle: legalCase.title,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showError('To\'lov saqlanmadi: $error');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final caseAsync = ref.watch(caseStreamProvider(widget.caseId));

    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'To\'lov qilish',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: caseAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: HomeColors.burgundy,
          ),
        ),
        error: (_, _) => const Center(
          child: Text('Ish topilmadi.'),
        ),
        data: (legalCase) {
          if (legalCase == null) {
            return const Center(child: Text('Ish topilmadi.'));
          }

          final remaining = legalCase.remainingAmount;
          final presets = _presetsFor(remaining);

          if (!_initializedPreset) {
            _initializedPreset = true;
            _selectedPreset = presets.isNotEmpty ? presets.last : null;
          }

          return _buildContent(legalCase, remaining, presets);
        },
      ),
    );
  }

  Widget _buildContent(
    LegalCase legalCase,
    double remaining,
    List<double> presets,
  ) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              _CaseHeaderCard(legalCase: legalCase),
              const SizedBox(height: 12),
              _PaymentInfoCard(legalCase: legalCase),
              const SizedBox(height: 12),
              _AmountSelectorCard(
                presets: presets,
                selectedPreset: _useCustomAmount ? null : _selectedPreset,
                customController: _customAmountController,
                onPresetSelected: (value) {
                  setState(() {
                    _selectedPreset = value;
                    _useCustomAmount = false;
                    _customAmountController.clear();
                  });
                },
                onCustomChanged: (value) {
                  setState(() {
                    _useCustomAmount = value.trim().isNotEmpty;
                  });
                },
              ),
              const SizedBox(height: 12),
              _MethodsCard(
                selectedMethodId: _selectedMethodId,
                onSelected: (id) => setState(() => _selectedMethodId = id),
              ),
            ],
          ),
        ),
        _BottomBar(
          amount: _effectiveAmount,
          isProcessing: _isProcessing,
          onSubmit: () => _submitPayment(legalCase),
        ),
      ],
    );
  }
}

class _CaseHeaderCard extends StatelessWidget {
  const _CaseHeaderCard({required this.legalCase});

  final LegalCase legalCase;

  @override
  Widget build(BuildContext context) {
    final statusColor = CaseStatus.colorFor(legalCase.status);
    final statusLabel = CaseStatus.labelFor(legalCase.status);
    final createdDate = legalCase.createdAt ?? legalCase.updatedAt;
    final caseNumber = CabinetFormatters.formatCaseNumber(
      legalCase.caseNumber.isNotEmpty ? legalCase.caseNumber : legalCase.id,
    );
    final hasPhoto = legalCase.lawyerPhotoUrl != null &&
        legalCase.lawyerPhotoUrl!.trim().isNotEmpty;

    return _Card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (caseNumber.isNotEmpty)
                  Text(
                    caseNumber,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.mutedText,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  legalCase.title.isNotEmpty ? legalCase.title : 'Ish',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
                if (legalCase.category.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    legalCase.category,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.burgundy.withValues(alpha: 0.85),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: HomeColors.mutedText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      CabinetFormatters.formatDate(createdDate),
                      style: const TextStyle(
                        fontSize: 12,
                        color: HomeColors.mutedText,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: HomeColors.mutedText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Yaratilgan: ${CabinetFormatters.formatTime(createdDate)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: HomeColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: HomeColors.avatarBackground,
                backgroundImage:
                    hasPhoto ? NetworkImage(legalCase.lawyerPhotoUrl!) : null,
                child: hasPhoto
                    ? null
                    : const Icon(
                        Icons.person_rounded,
                        color: HomeColors.burgundy,
                        size: 22,
                      ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 120,
                child: Text(
                  legalCase.lawyerName.isNotEmpty
                      ? legalCase.lawyerName
                      : 'Advokat',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              const Text(
                'Advokat',
                style: TextStyle(
                  fontSize: 11,
                  color: HomeColors.mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentInfoCard extends StatelessWidget {
  const _PaymentInfoCard({required this.legalCase});

  final LegalCase legalCase;

  @override
  Widget build(BuildContext context) {
    final serviceLabel = legalCase.paymentServiceName.trim().isNotEmpty
        ? legalCase.paymentServiceName.trim()
        : (legalCase.title.isNotEmpty ? legalCase.title : '—');

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'To\'lov ma\'lumotlari',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HomeColors.titleText,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HomeColors.burgundy.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'Xizmat turi',
                  style: TextStyle(
                    fontSize: 13,
                    color: HomeColors.mutedText,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    serviceLabel,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: HomeColors.mutedText,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _AmountRow(
            label: 'Kelishilgan summa',
            value: CabinetFormatters.formatAmount(legalCase.agreedAmount),
            valueColor: HomeColors.titleText,
          ),
          const SizedBox(height: 10),
          _AmountRow(
            label: 'To\'langan',
            value: CabinetFormatters.formatAmount(legalCase.paidAmount),
            valueColor: const Color(0xFF2E7D32),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: HomeColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Text(
                  'Qolgan summa',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: HomeColors.titleText,
                  ),
                ),
                const Spacer(),
                Text(
                  CabinetFormatters.formatAmount(legalCase.remainingAmount),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.burgundy,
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

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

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
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _AmountSelectorCard extends StatelessWidget {
  const _AmountSelectorCard({
    required this.presets,
    required this.selectedPreset,
    required this.customController,
    required this.onPresetSelected,
    required this.onCustomChanged,
  });

  final List<double> presets;
  final double? selectedPreset;
  final TextEditingController customController;
  final ValueChanged<double> onPresetSelected;
  final ValueChanged<String> onCustomChanged;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'To\'lov summasini tanlang',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HomeColors.titleText,
            ),
          ),
          const SizedBox(height: 14),
          if (presets.isNotEmpty)
            Row(
              children: [
                for (var i = 0; i < presets.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _PresetButton(
                      amount: presets[i],
                      selected: selectedPreset == presets[i],
                      onTap: () => onPresetSelected(presets[i]),
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 14),
          const Text(
            'Boshqa summa',
            style: TextStyle(
              fontSize: 13,
              color: HomeColors.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: customController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: onCustomChanged,
            decoration: InputDecoration(
              hintText: '0',
              suffixText: 'so\'m',
              filled: true,
              fillColor: HomeColors.background,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
        ],
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  const _PresetButton({
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final double amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? HomeColors.burgundy.withValues(alpha: 0.06)
              : HomeColors.cardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? HomeColors.burgundy
                : HomeColors.burgundy.withValues(alpha: 0.15),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Text(
              CabinetFormatters.formatAmount(amount),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? HomeColors.burgundy : HomeColors.titleText,
              ),
            ),
            if (selected)
              Positioned(
                top: -10,
                right: -2,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: HomeColors.burgundy,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MethodsCard extends StatelessWidget {
  const _MethodsCard({
    required this.selectedMethodId,
    required this.onSelected,
  });

  final String selectedMethodId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'To\'lov usulini tanlang',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HomeColors.titleText,
            ),
          ),
          const SizedBox(height: 6),
          for (final method in _paymentMethods)
            _MethodTile(
              method: method,
              selected: method.id == selectedMethodId,
              onTap: () => onSelected(method.id),
            ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final _PaymentMethodOption method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? HomeColors.burgundy : HomeColors.mutedText,
              size: 22,
            ),
            const SizedBox(width: 12),
            Container(
              width: 54,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: method.badgeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                method.badge,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: method.badgeColor,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    method.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: HomeColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: HomeColors.mutedText,
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.amount,
    required this.isProcessing,
    required this.onSubmit,
  });

  final double amount;
  final bool isProcessing;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'To\'lonadigan summa',
                          style: TextStyle(
                            fontSize: 12,
                            color: HomeColors.mutedText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CabinetFormatters.formatAmount(amount),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: HomeColors.burgundy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: isProcessing ? null : onSubmit,
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeColors.burgundy,
                        minimumSize: const Size(0, 52),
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
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    'To\'lovni davom ettirish',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 18),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 13,
                    color: HomeColors.mutedText,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'To\'lovlar xavfsiz va himoyalangan',
                    style: TextStyle(
                      fontSize: 11,
                      color: HomeColors.mutedText.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
