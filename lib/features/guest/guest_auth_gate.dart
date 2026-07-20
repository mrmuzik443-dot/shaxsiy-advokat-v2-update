import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_bottom_nav.dart';

/// Protected actions a guest may attempt. After successful auth the app
/// resumes exactly where the user intended — never back to Splash/Login.
enum GuestPendingAction {
  openCabinet,
  openProfileTab,
  openAiChat,
  postLegalRequest,
  openNotifications,
  hireLawyer,
  saveFavorite,
}

/// Snapshot of a guest's in-progress protected action (stored until OTP
/// completes, then consumed by [PostAuthNavigation] / [HomePage]).
class GuestPendingIntent {
  const GuestPendingIntent({
    required this.action,
    this.lawyerId,
    this.lawyerName,
    this.lawyerPhotoUrl,
  });

  final GuestPendingAction action;
  final String? lawyerId;
  final String? lawyerName;
  final String? lawyerPhotoUrl;
}

/// Holds the pending guest intent across the Phone → OTP auth stack.
abstract final class GuestAuthGate {
  static GuestPendingIntent? _pending;

  static GuestPendingIntent? peekPending() => _pending;

  static GuestPendingIntent? takePending() {
    final intent = _pending;
    _pending = null;
    return intent;
  }

  static void setPending(GuestPendingIntent intent) {
    _pending = intent;
  }

  static HomeTab? initialTabFor(GuestPendingAction? action) {
    return switch (action) {
      GuestPendingAction.openCabinet => HomeTab.cabinet,
      GuestPendingAction.openProfileTab => HomeTab.profile,
      GuestPendingAction.openAiChat => HomeTab.ai,
      GuestPendingAction.openNotifications => HomeTab.home,
      GuestPendingAction.postLegalRequest => HomeTab.home,
      GuestPendingAction.hireLawyer => HomeTab.lawyers,
      GuestPendingAction.saveFavorite => HomeTab.lawyers,
      null => null,
    };
  }
}
