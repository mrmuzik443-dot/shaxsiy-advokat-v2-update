import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shaxsiy_advokat_v2/firebase_options.dart';
import 'package:shaxsiy_advokat_v2/main.dart';
import 'support/firebase_test_credentials.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Firebase test phone login reaches home dashboard', (tester) async {
    requireFirebaseTestCredentials();

    final overflowErrors = <FlutterErrorDetails>[];
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('RenderFlex overflowed')) {
        overflowErrors.add(details);
      }
      originalOnError?.call(details);
    };
    addTearDown(() {
      FlutterError.onError = originalOnError;
    });

    await Firebase.initializeApp(options: DefaultFirebaseOptions.web);
    await tester.pumpWidget(const ShaxsiyAdvokatApp());
    await tester.pumpAndSettle(const Duration(seconds: 3));

    await tester.enterText(find.byType(TextFormField).first, firebaseTestPhone);
    await tester.pumpAndSettle();

    // OTP path button (password "Kirish" is a UI placeholder only).
    await tester.tap(find.widgetWithText(OutlinedButton, 'Continue with SMS OTP'));
    await tester.pumpAndSettle(const Duration(seconds: 8));

    await tester.enterText(find.byType(TextField), firebaseTestOtp);
    await tester.pumpAndSettle(const Duration(seconds: 15));

    expect(find.text('AI Yuridik yordamchi'), findsOneWidget);
    expect(find.text("Yuridik ish e'lon qilish"), findsOneWidget);
    expect(find.text('24/7 Online yuridik yordam'), findsOneWidget);
    expect(find.text('Tavsiya etilgan advokatlar'), findsNothing);
    expect(find.text('Tezkor amallar'), findsNothing);
    expect(overflowErrors, isEmpty);
  });
}
