abstract final class LegalRequestStatus {
  static const pending = 'pending';
  static const waitingForOffers = 'waiting_for_offers';
  static const accepted = 'accepted';
  static const rejected = 'rejected';
  // A private ("Advokatga ish topshirish") request whose targeted lawyer
  // declined. The case stays in the client cabinet so the client can resend
  // the SAME request to a different lawyer.
  static const lawyerRejected = 'lawyer_rejected';
}
