import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/widgets/lawyer_dashboard_body.dart';

void main() {
  Future<void> pumpWithOverflowTracking(
    WidgetTester tester,
    Widget child,
    List<FlutterErrorDetails> overflowErrors,
  ) async {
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

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: HomeColors.background,
        ),
        home: child,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('LawyerDashboardBody renders without overflow', (tester) async {
    final overflowErrors = <FlutterErrorDetails>[];
    await pumpWithOverflowTracking(
      tester,
      Scaffold(
        body: LawyerDashboardBody(
          lawyerName: 'Alisher',
          lawyerId: 'test-lawyer-id',
          onNotificationTap: () {},
          onAiChatTap: () {},
        ),
      ),
      overflowErrors,
    );

    expect(find.text('Bugungi reja'), findsOneWidget);
    expect(find.text('AI yordamchi'), findsOneWidget);
    expect(overflowErrors, isEmpty);
  });

  testWidgets('Pending approval content renders without overflow', (tester) async {
    final overflowErrors = <FlutterErrorDetails>[];
    await pumpWithOverflowTracking(
      tester,
      const Scaffold(
        backgroundColor: HomeColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.hourglass_top_rounded, size: 56, color: HomeColors.gold),
                  SizedBox(height: 28),
                  Text(
                    'Arizangiz yuborildi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HomeColors.burgundy,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Administrator tekshiruvdan so\'ng profilingiz faollashtiriladi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HomeColors.subtitleText,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      overflowErrors,
    );

    expect(find.text('Arizangiz yuborildi'), findsOneWidget);
    expect(overflowErrors, isEmpty);
  });

  testWidgets('Lawyer rejected content renders without overflow', (tester) async {
    final overflowErrors = <FlutterErrorDetails>[];
    await pumpWithOverflowTracking(
      tester,
      const Scaffold(
        backgroundColor: HomeColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cancel_outlined, size: 56, color: Colors.red),
                  SizedBox(height: 28),
                  Text(
                    'Arizangiz rad etildi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HomeColors.burgundy,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      overflowErrors,
    );

    expect(find.text('Arizangiz rad etildi'), findsOneWidget);
    expect(overflowErrors, isEmpty);
  });
}
