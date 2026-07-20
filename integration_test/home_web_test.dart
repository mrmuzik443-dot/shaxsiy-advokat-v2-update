import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shaxsiy_advokat_v2/firebase_options.dart';
import 'package:shaxsiy_advokat_v2/main.dart';
import 'support/firebase_test_credentials.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login via Firebase test phone and verify home screen', (tester) async {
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

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await tester.pumpWidget(const ShaxsiyAdvokatApp());

    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('Kirish'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), firebaseTestPhone);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Kirish'));
    await tester.pumpAndSettle(const Duration(seconds: 8));

    final otpField = find.byType(TextField);
    expect(otpField, findsWidgets);

    await tester.enterText(otpField.first, firebaseTestOtp);
    await tester.pumpAndSettle(const Duration(seconds: 15));

    expect(
      find.text('AI Yuridik yordamchi'),
      findsOneWidget,
      reason: 'Home AI card should be visible',
    );
    expect(
      find.text("Yuridik ish e'lon qilish"),
      findsOneWidget,
      reason: 'Job posting card should be visible',
    );
    expect(
      find.text('Advokatlar'),
      findsWidgets,
      reason: 'Advokatlar label should appear on home and nav',
    );
    expect(
      find.text('Tavsiya etilgan advokatlar'),
      findsOneWidget,
      reason: 'Recommended lawyers section should be visible',
    );
    expect(
      find.text('Asosiy'),
      findsOneWidget,
      reason: 'Bottom nav home tab should be visible',
    );
    expect(
      find.text('Kabinet'),
      findsOneWidget,
      reason: 'Bottom nav cabinet tab should be visible',
    );
    expect(
      find.text('Profil'),
      findsOneWidget,
      reason: 'Bottom nav profile tab should be visible',
    );
    expect(
      find.text('Tezkor amallar'),
      findsNothing,
      reason: 'Quick actions section was removed from home',
    );

    expect(
      overflowErrors,
      isEmpty,
      reason: 'No RenderFlex overflow errors during home screen render',
    );
  });
}
