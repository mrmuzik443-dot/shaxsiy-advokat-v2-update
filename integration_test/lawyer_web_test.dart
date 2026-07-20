import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/features/auth/presentation/pages/register_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_home_screen.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/lawyer_rejected_screen.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/pages/pending_approval_screen.dart';
import 'package:shaxsiy_advokat_v2/firebase_options.dart';
import 'package:shaxsiy_advokat_v2/main.dart';
import 'support/firebase_test_credentials.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<List<FlutterErrorDetails>> trackOverflow(
    Future<void> Function() body,
  ) async {
    final overflowErrors = <FlutterErrorDetails>[];
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('RenderFlex overflowed')) {
        overflowErrors.add(details);
      }
      originalOnError?.call(details);
    };
    try {
      await body();
    } finally {
      FlutterError.onError = originalOnError;
    }
    return overflowErrors;
  }

  testWidgets('lawyer registration reaches pending approval screen', (tester) async {
    requireFirebaseTestCredentials();

    final overflowErrors = await trackOverflow(() async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await tester.pumpWidget(const ShaxsiyAdvokatApp());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await tester.tap(find.text('Ro\'yxatdan o\'tish'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterPage), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ismingizni kiriting'),
        'Test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Familiyangizni kiriting'),
        'Advokat',
      );

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(UserRoles.lawyer).last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).last, firebaseTestPhone);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Davom etish'));
      await tester.pumpAndSettle(const Duration(seconds: 8));

      final otpField = find.byType(TextField);
      expect(otpField, findsWidgets);

      await tester.enterText(otpField.first, firebaseTestOtp);
      await tester.pumpAndSettle(const Duration(seconds: 15));

      expect(
        find.text('Arizangiz yuborildi'),
        findsOneWidget,
        reason: 'Pending approval screen should appear after lawyer OTP',
      );
    });

    expect(overflowErrors, isEmpty);
  });

  testWidgets('lawyer home screen UI renders without overflow', (tester) async {
    final overflowErrors = await trackOverflow(() async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: LawyerHomeScreen(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(find.text('Bugungi brifing'), findsOneWidget);
      expect(find.text('AI Yuridik yordamchi'), findsOneWidget);
      expect(find.text('Asosiy'), findsOneWidget);
      expect(find.text('Kabinet'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      await tester.tap(find.text('Kabinet'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.tap(find.byIcon(Icons.smart_toy_rounded));
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    expect(overflowErrors, isEmpty);
  });

  testWidgets('lawyer status screens render without overflow', (tester) async {
    final overflowErrors = await trackOverflow(() async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      await tester.pumpWidget(
        MaterialApp(home: PendingApprovalScreen(uid: 'test-uid-no-doc')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.pumpWidget(
        MaterialApp(home: LawyerRejectedScreen(uid: 'test-uid-no-doc')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    expect(overflowErrors, isEmpty);
  });
}
