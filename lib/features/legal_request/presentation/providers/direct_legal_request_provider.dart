import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/models/legal_request_file.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/data/services/legal_request_service.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/providers/legal_request_provider.dart';

final submitDirectLegalRequestProvider = Provider<LegalRequestService>(
  (ref) => ref.read(legalRequestServiceProvider),
);

class DirectLegalRequestTarget {
  const DirectLegalRequestTarget({
    required this.lawyerId,
    required this.lawyerName,
    required this.lawyerPhotoUrl,
  });

  final String lawyerId;
  final String lawyerName;
  final String lawyerPhotoUrl;
}

class DirectLegalRequestFormState {
  const DirectLegalRequestFormState({
    this.category = '',
    this.title = '',
    this.description = '',
    this.attachments = const [],
    this.isSubmitting = false,
    this.errorMessage,
  });

  final String category;
  final String title;
  final String description;
  final List<LegalRequestFileDraft> attachments;
  final bool isSubmitting;
  final String? errorMessage;

  DirectLegalRequestFormState copyWith({
    String? category,
    String? title,
    String? description,
    List<LegalRequestFileDraft>? attachments,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DirectLegalRequestFormState(
      category: category ?? this.category,
      title: title ?? this.title,
      description: description ?? this.description,
      attachments: attachments ?? this.attachments,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DirectLegalRequestFormController
    extends Notifier<DirectLegalRequestFormState> {
  DirectLegalRequestTarget? _target;

  void setTarget(DirectLegalRequestTarget target) {
    _target = target;
  }

  @override
  DirectLegalRequestFormState build() => const DirectLegalRequestFormState();

  void reset() {
    state = const DirectLegalRequestFormState();
  }

  void selectCategory(String value) {
    state = state.copyWith(category: value, clearError: true);
  }

  void updateTitle(String value) {
    state = state.copyWith(title: value, clearError: true);
  }

  void updateDescription(String value) {
    state = state.copyWith(description: value, clearError: true);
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
    if (_target == null || _target!.lawyerId.isEmpty) {
      return 'Advokat tanlanmagan.';
    }
    if (state.title.trim().isEmpty) {
      return 'Sarlavhani kiriting.';
    }
    if (state.description.trim().isEmpty) {
      return 'Tavsifni kiriting.';
    }
    if (state.category.trim().isEmpty) {
      return 'Mutaxassislikni tanlang.';
    }
    return null;
  }

  Future<void> submit() async {
    final validationError = validate();
    if (validationError != null) {
      state = state.copyWith(errorMessage: validationError);
      return;
    }

    final target = _target;
    if (target == null) return;

    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final userRepository = ref.read(firestoreUserRepositoryProvider);
      final service = ref.read(submitDirectLegalRequestProvider);
      final user = await userRepository.getCurrentUserDocument();

      final clientId = user?.id;
      if (clientId == null) {
        throw StateError('Foydalanuvchi ma\'lumotlari topilmadi.');
      }

      final clientName =
          '${user!.firstName} ${user.lastName}'.trim().isNotEmpty
              ? '${user.firstName} ${user.lastName}'.trim()
              : 'Foydalanuvchi';

      await service.submitDirect(
        clientId: clientId,
        clientName: clientName,
        clientPhone: user.phone,
        category: state.category,
        title: state.title,
        description: state.description,
        files: state.attachments,
        targetLawyerId: target.lawyerId,
        targetLawyerName: target.lawyerName,
        targetLawyerPhoto: target.lawyerPhotoUrl,
      );

      state = const DirectLegalRequestFormState();
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.toString(),
      );
      rethrow;
    }
  }
}

final directLegalRequestFormControllerProvider = NotifierProvider<
    DirectLegalRequestFormController, DirectLegalRequestFormState>(
  DirectLegalRequestFormController.new,
);
