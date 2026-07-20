import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/legal_request_wizard_page.dart';



/// Backward-compatible wrapper around the unified [LegalRequestWizardPage]
/// running in private ("Advokatga ish topshirish") mode.

class DirectLegalRequestPage extends ConsumerWidget {

  const DirectLegalRequestPage({

    super.key,

    required this.lawyerId,

    required this.lawyerName,

    required this.lawyerPhotoUrl,

  });



  final String lawyerId;

  final String lawyerName;

  final String lawyerPhotoUrl;



  @override

  Widget build(BuildContext context, WidgetRef ref) {

    return LegalRequestWizardPage(

      targetLawyerId: lawyerId,

      targetLawyerName: lawyerName,

      targetLawyerPhotoUrl: lawyerPhotoUrl,

    );

  }

}


