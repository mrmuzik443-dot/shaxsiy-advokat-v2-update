import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shaxsiy_advokat_v2/firebase_options.dart';
import 'package:shaxsiy_advokat_v2/main.dart';
import 'support/firebase_test_credentials.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loginWithFirebaseTestPhone(WidgetTester tester) async {
    requireFirebaseTestCredentials();

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await tester.pumpWidget(const ShaxsiyAdvokatApp());
    await tester.pumpAndSettle(const Duration(seconds: 3));

    await tester.enterText(find.byType(TextFormField), firebaseTestPhone);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Kirish'));
    await tester.pumpAndSettle(const Duration(seconds: 12));

    expect(find.text('Tasdiqlash kodi'), findsOneWidget);

    final otpField = find.byType(TextField);
    expect(otpField, findsWidgets);

    await tester.enterText(otpField.first, firebaseTestOtp);
    await tester.pumpAndSettle(const Duration(seconds: 20));
  }

  testWidgets('Firebase Console test phone authenticates via standard flow', (
    tester,
  ) async {
    await loginWithFirebaseTestPhone(tester);

    expect(find.textContaining('operation-not-allowed'), findsNothing);
    expect(find.textContaining('SMS unable to be sent'), findsNothing);

    final reachedAppShell = find.text('Asosiy').evaluate().isNotEmpty ||
        find.text('Arizangiz yuborildi').evaluate().isNotEmpty ||
        find.text('AI Yuridik yordamchi').evaluate().isNotEmpty;

    expect(
      reachedAppShell,
      isTrue,
      reason: 'Firebase test OTP should complete authentication',
    );
  });
}
