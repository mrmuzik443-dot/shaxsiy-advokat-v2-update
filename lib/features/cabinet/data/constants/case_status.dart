import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

/// Case lifecycle values stored on `legal_requests.status`.
///
/// Technical (Firestore) values are English. Older demo documents may still
/// use Uzbek status strings — [normalize] maps those on read so queries and
/// UI keep working without a one-shot data wipe.
abstract final class CaseStatus {
  static const waitingForOffers = 'waiting_for_offers';
  // Private ("Advokatga ish topshirish") request sent to a single lawyer,
  // waiting for that lawyer to accept. Stored as `pending` on the request doc.
  static const waitingLawyer = 'pending';
  // Targeted lawyer declined a private request. The case stays in the client
  // cabinet so the client can pick another lawyer without re-entering data.
  static const lawyerRejected = 'lawyer_rejected';
  static const accepted = 'accepted';
  static const active = 'active';
  static const inProgress = 'in_progress';
  static const lawyerAssigned = 'lawyer_assigned';
  static const documentsRequired = 'documents_required';
  static const awaitingDocuments = 'awaiting_documents';
  static const awaitingResponse = 'awaiting_response';
  static const completed = 'completed';
  static const cancelled = 'cancelled';

  /// Legacy Uzbek values still present in older Firestore documents.
  static const completedLegacy = 'Yakunlangan';
  static const cancelledLegacy = 'Bekor qilingan';
  static const inProgressLegacy = 'Jarayonda';
  static const lawyerAssignedLegacy = 'Advokat tayinlangan';
  static const documentsRequiredLegacy = 'Qo\'shimcha hujjat kerak';
  static const awaitingDocumentsLegacy = 'Hujjat kutilmoqda';
  static const awaitingResponseLegacy = 'Javob kutilmoqda';

  /// Canonical English statuses plus legacy Uzbek strings for Firestore
  /// `whereIn` queries during the transition period.
  static const List<String> queryValues = [
    waitingForOffers,
    waitingLawyer,
    lawyerRejected,
    accepted,
    active,
    inProgress,
    lawyerAssigned,
    documentsRequired,
    awaitingDocuments,
    awaitingResponse,
    completed,
    cancelled,
    completedLegacy,
    cancelledLegacy,
    inProgressLegacy,
    lawyerAssignedLegacy,
    documentsRequiredLegacy,
    awaitingDocumentsLegacy,
    awaitingResponseLegacy,
  ];

  static String normalize(String status) {
    switch (status) {
      case inProgressLegacy:
        return inProgress;
      case lawyerAssignedLegacy:
        return lawyerAssigned;
      case documentsRequiredLegacy:
        return documentsRequired;
      case awaitingDocumentsLegacy:
        return awaitingDocuments;
      case awaitingResponseLegacy:
        return awaitingResponse;
      case completedLegacy:
        return completed;
      case cancelledLegacy:
        return cancelled;
      default:
        return status;
    }
  }

  static bool isCompleted(String status) {
    return normalize(status) == completed;
  }

  static bool isCancelled(String status) {
    return normalize(status) == cancelled;
  }

  static Color colorFor(String status) {
    switch (normalize(status)) {
      case accepted:
      case active:
      case lawyerAssigned:
        return const Color(0xFF2E7D32);
      case completed:
        return const Color(0xFF2E7D32);
      case inProgress:
        return const Color(0xFF1565C0);
      case documentsRequired:
      case awaitingDocuments:
        return const Color(0xFF1565C0);
      case awaitingResponse:
      case waitingForOffers:
      case waitingLawyer:
        return const Color(0xFFF9A825);
      case lawyerRejected:
        return const Color(0xFFEF6C00);
      case cancelled:
        return const Color(0xFFC62828);
      default:
        return HomeColors.burgundy;
    }
  }

  static Color backgroundFor(String status) {
    return colorFor(status).withValues(alpha: 0.1);
  }

  static String labelFor(String status) {
    switch (normalize(status)) {
      case waitingForOffers:
        return 'Takliflar kutilmoqda';
      case waitingLawyer:
        return 'Taklif yuborildi';
      case lawyerRejected:
        return 'Yangi advokat tanlanmoqda';
      case accepted:
      case active:
        return 'Faol';
      case inProgress:
        return 'Jarayonda';
      case lawyerAssigned:
        return 'Advokat tayinlangan';
      case documentsRequired:
      case awaitingDocuments:
        return 'Hujjat kutilmoqda';
      case awaitingResponse:
        return 'Javob kutilmoqda';
      case completed:
        return 'Yakunlangan';
      case cancelled:
        return 'Bekor qilingan';
      default:
        return status;
    }
  }
}
