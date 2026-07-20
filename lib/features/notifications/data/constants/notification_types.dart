abstract final class NotificationTypes {
  static const requestAccepted = 'requestAccepted';
  static const requestRejected = 'requestRejected';
  static const newMessage = 'newMessage';
  static const paymentRequested = 'paymentRequested';
  static const paymentCompleted = 'paymentCompleted';
  static const caseCompleted = 'caseCompleted';
  static const directLegalRequest = 'directLegalRequest';

  // Notification Center taxonomy.
  static const lawyerMessage = 'lawyer_message';
  static const lawyerAccepted = 'lawyer_accepted';
  static const newOffer = 'new_offer';
  static const payment = 'payment';
  static const system = 'system';
  static const admin = 'admin';
  static const announcement = 'announcement';
  static const appUpdate = 'app_update';

  // Extended taxonomy (unified client/lawyer notification system).
  static const publicRequestAssigned = 'public_request_assigned';
  static const newDocument = 'new_document';
  static const paymentConfirmed = 'payment_confirmed';
  static const paymentReminder = 'payment_reminder';
  static const caseStatusChanged = 'case_status_changed';
  static const taskAssigned = 'task_assigned';
  static const deadlineReminder = 'deadline_reminder';
}

/// Recipient role stored on each notification so the same collection can be
/// shared by the Client and Lawyer apps.
abstract final class NotificationRoles {
  static const client = 'client';
  static const lawyer = 'lawyer';
}

/// Logical destination screens used for deep-linking. Stored on the
/// notification document (`targetScreen`) together with `targetArguments`
/// so both apps resolve navigation identically.
abstract final class NotificationTargets {
  static const none = '';
  static const caseWorkspace = 'case_workspace';
  static const chat = 'chat';
  static const documents = 'documents';
  static const payment = 'payment';
  static const rating = 'rating';
  static const cabinetCompleted = 'cabinet_completed';
  static const announcement = 'announcement';
  static const appUpdate = 'app_update';
}
