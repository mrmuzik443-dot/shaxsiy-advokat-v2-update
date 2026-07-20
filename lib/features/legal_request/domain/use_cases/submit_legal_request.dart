import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/data/services/legal_request_service.dart';



class SubmitLegalRequestParams {

  const SubmitLegalRequestParams({

    required this.clientId,

    required this.clientName,

    required this.clientPhone,

    required this.category,

    required this.title,

    required this.description,

    required this.budget,

    required this.files,

    this.currency = 'UZS',

  });



  final String clientId;

  final String clientName;

  final String clientPhone;

  final String category;

  final String title;

  final String description;

  final double budget;

  final String currency;

  final List<LegalRequestFileDraft> files;

}



class SubmitLegalRequest {

  const SubmitLegalRequest(this._service);



  final LegalRequestService _service;



  Future<String> call(SubmitLegalRequestParams params) {

    return _service.submit(

      clientId: params.clientId,

      clientName: params.clientName,

      clientPhone: params.clientPhone,

      category: params.category,

      title: params.title,

      description: params.description,

      budget: params.budget,

      currency: params.currency,

      files: params.files,

    );

  }

}


