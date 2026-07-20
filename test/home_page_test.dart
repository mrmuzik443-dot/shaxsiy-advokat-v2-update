import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_bottom_nav.dart';

import 'package:shaxsiy_advokat_v2/features/home/presentation/widgets/home_dashboard_body.dart';



void main() {

  testWidgets('Home dashboard renders without overflow', (tester) async {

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



    tester.view.physicalSize = const Size(390, 844);

    tester.view.devicePixelRatio = 1.0;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);



    await tester.pumpWidget(

      MaterialApp(

        home: Scaffold(

          body: HomeDashboardBody(userName: 'Test'),

          bottomNavigationBar: HomeBottomNav(

            currentTab: HomeTab.home,

            onTabSelected: (_) {},

          ),

        ),

      ),

    );

    await tester.pumpAndSettle();



    expect(find.text('AI Yuridik yordamchi'), findsOneWidget);

    expect(find.text("Yuridik ish e'lon qilish"), findsOneWidget);

    expect(find.text('Advokatlarni ko\'rish'), findsWidgets);

    expect(find.text('24/7 Online yuridik yordam'), findsOneWidget);

    expect(find.text('Tavsiya etilgan advokatlar'), findsNothing);

    expect(find.text('Tezkor amallar'), findsNothing);

    expect(find.text('Asosiy'), findsOneWidget);



    expect(overflowErrors, isEmpty);

  });

}


