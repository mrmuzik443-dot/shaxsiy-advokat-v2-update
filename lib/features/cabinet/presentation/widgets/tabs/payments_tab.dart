import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/features/cabinet/presentation/widgets/cabinet_empty_state.dart';

class PaymentsTab extends StatelessWidget {
  const PaymentsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const CabinetEmptyState(
      message: 'Hozircha to\'lovlar mavjud emas.',
      icon: Icons.receipt_long_outlined,
    );
  }
}
