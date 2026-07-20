import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shaxsiy_advokat_v2/features/auth/data/firestore_user_repository.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/data/repositories/firebase_legal_request_storage_repository.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/data/repositories/firestore_legal_request_repository.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/data/services/legal_request_service.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/domain/entities/legal_request_type.dart';

import 'package:shaxsiy_advokat_v2/features/legal_request/domain/use_cases/submit_legal_request.dart';



final legalRequestServiceProvider = Provider<LegalRequestService>((ref) {

  return LegalRequestService(

    repository: FirestoreLegalRequestRepository(),

    storageRepository: FirebaseLegalRequestStorageRepository(),

  );

});



final submitLegalRequestProvider = Provider<SubmitLegalRequest>((ref) {

  return SubmitLegalRequest(ref.read(legalRequestServiceProvider));

});



final firestoreUserRepositoryProvider = Provider<FirestoreUserRepository>(

  (ref) => FirestoreUserRepository(),

);



class LegalRequestFormState {

  const LegalRequestFormState({

    this.category = '',

    this.title = '',

    this.description = '',

    this.budget = '',

    this.region = '',

    this.district = '',

    this.meetingType = '',

    this.deadline,

    this.contactMethod = '',

    this.attachments = const [],

    this.targetLawyerId,

    this.targetLawyerName,

    this.targetLawyerPhotoUrl,

    this.isSubmitting = false,

    this.errorMessage,

  });



  final String category;

  final String title;

  final String description;

  final String budget;

  final String region;

  final String district;

  final String meetingType;

  final DateTime? deadline;

  final String contactMethod;

  final List<LegalRequestFileDraft> attachments;

  final String? targetLawyerId;

  final String? targetLawyerName;

  final String? targetLawyerPhotoUrl;

  final bool isSubmitting;

  final String? errorMessage;



  bool get isDirect =>

      targetLawyerId != null && targetLawyerId!.trim().isNotEmpty;



  LegalRequestFormState copyWith({

    String? category,

    String? title,

    String? description,

    String? budget,

    String? region,

    String? district,

    String? meetingType,

    DateTime? deadline,

    String? contactMethod,

    List<LegalRequestFileDraft>? attachments,

    String? targetLawyerId,

    String? targetLawyerName,

    String? targetLawyerPhotoUrl,

    bool? isSubmitting,

    String? errorMessage,

    bool clearError = false,

    bool clearTarget = false,

    bool clearDeadline = false,

  }) {

    return LegalRequestFormState(

      category: category ?? this.category,

      title: title ?? this.title,

      description: description ?? this.description,

      budget: budget ?? this.budget,

      region: region ?? this.region,

      district: district ?? this.district,

      meetingType: meetingType ?? this.meetingType,

      deadline: clearDeadline ? null : (deadline ?? this.deadline),

      contactMethod: contactMethod ?? this.contactMethod,

      attachments: attachments ?? this.attachments,

      targetLawyerId:

          clearTarget ? null : (targetLawyerId ?? this.targetLawyerId),

      targetLawyerName:

          clearTarget ? null : (targetLawyerName ?? this.targetLawyerName),

      targetLawyerPhotoUrl: clearTarget

          ? null

          : (targetLawyerPhotoUrl ?? this.targetLawyerPhotoUrl),

      isSubmitting: isSubmitting ?? this.isSubmitting,

      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),

    );

  }

}



class LegalRequestFormController extends Notifier<LegalRequestFormState> {

  @override

  LegalRequestFormState build() => const LegalRequestFormState();



  void reset({

    String? targetLawyerId,

    String? targetLawyerName,

    String? targetLawyerPhotoUrl,

  }) {

    state = LegalRequestFormState(

      targetLawyerId: targetLawyerId,

      targetLawyerName: targetLawyerName,

      targetLawyerPhotoUrl: targetLawyerPhotoUrl,

    );

  }



  void selectCategory(String category) {

    state = state.copyWith(category: category, clearError: true);

  }



  void updateTitle(String value) {

    state = state.copyWith(title: value, clearError: true);

  }



  void updateDescription(String value) {

    state = state.copyWith(description: value, clearError: true);

  }



  void updateBudget(String value) {

    state = state.copyWith(budget: value, clearError: true);

  }



  void updateRegion(String value) {

    state = state.copyWith(region: value, clearError: true);

  }



  void updateDistrict(String value) {

    state = state.copyWith(district: value, clearError: true);

  }



  void updateMeetingType(String value) {

    state = state.copyWith(meetingType: value, clearError: true);

  }



  void updateDeadline(DateTime? value) {

    state = value == null

        ? state.copyWith(clearDeadline: true, clearError: true)

        : state.copyWith(deadline: value, clearError: true);

  }



  void updateContactMethod(String value) {

    state = state.copyWith(contactMethod: value, clearError: true);

  }



  void addAttachment(LegalRequestFileDraft attachment) {

    state = state.copyWith(

      attachments: [...state.attachments, attachment],

      clearError: true,

    );

  }



  void removeAttachment(String id) {

    state = state.copyWith(

      attachments:

          state.attachments.where((attachment) => attachment.id != id).toList(),

      clearError: true,

    );

  }



  String? validate() {

    if (state.isDirect &&

        (state.targetLawyerId == null || state.targetLawyerId!.isEmpty)) {

      return 'Advokat tanlanmagan.';

    }

    // Only the detailed description is mandatory. Title (sarlavha) and short

    // description are optional for both public and private flows.

    if (state.description.trim().isEmpty) {

      return 'Iltimos, masalangizni batafsil yozing.';

    }

    if (state.category.trim().isEmpty) {

      return 'Mutaxassislikni tanlang.';

    }

    if (state.isDirect) {

      return null;

    }

    final budgetValue = double.tryParse(state.budget.replaceAll(' ', ''));

    if (budgetValue == null || budgetValue <= 0) {

      return 'Byudjetni kiriting.';

    }

    if (state.region.trim().isEmpty) {

      return 'Viloyatni tanlang.';

    }

    if (state.district.trim().isEmpty) {

      return 'Tumanni kiriting.';

    }

    return null;

  }



  Future<String?> submit() async {

    final validationError = validate();

    if (validationError != null) {

      state = state.copyWith(errorMessage: validationError);

      return null;

    }



    state = state.copyWith(isSubmitting: true, clearError: true);



    try {

      final userRepository = ref.read(firestoreUserRepositoryProvider);

      final service = ref.read(legalRequestServiceProvider);

      final user = await userRepository.getCurrentUserDocument();



      final clientId = user?.id;

      if (clientId == null) {

        throw StateError('Foydalanuvchi ma\'lumotlari topilmadi.');

      }



      final clientName =

          '${user!.firstName} ${user.lastName}'.trim().isNotEmpty

              ? '${user.firstName} ${user.lastName}'.trim()

              : 'Foydalanuvchi';

      final clientPhone = user.phone;

      final String requestId;

      if (state.isDirect) {

        requestId = await service.submitDirect(

          clientId: clientId,

          clientName: clientName,

          clientPhone: clientPhone,

          title: state.title,

          description: state.description,

          files: state.attachments,

          targetLawyerId: state.targetLawyerId!,

          targetLawyerName: state.targetLawyerName ?? 'Advokat',

          targetLawyerPhoto: state.targetLawyerPhotoUrl ?? '',

          category: state.category,

        );

      } else {

        final budget = double.parse(state.budget.replaceAll(' ', ''));

        requestId = await service.submit(

          clientId: clientId,

          clientName: clientName,

          clientPhone: clientPhone,

          category: state.category,

          title: state.title,

          description: state.description,

          budget: budget,

          currency: LegalRequestCurrency.uzs,

          files: state.attachments,

          deadline: state.deadline,

          region: state.region,

          district: state.district,

          meetingType: state.meetingType,

        );

      }



      state = const LegalRequestFormState();

      return requestId;

    } catch (error) {

      state = state.copyWith(

        isSubmitting: false,

        errorMessage: error.toString(),

      );

      rethrow;

    }

  }

}



final legalRequestFormControllerProvider =

    NotifierProvider<LegalRequestFormController, LegalRequestFormState>(

  LegalRequestFormController.new,

);


