import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/auth/data/auth_flow_logger.dart';
import 'package:shaxsiy_advokat_v2/features/splash/presentation/pages/splash_page.dart';
import 'package:shaxsiy_advokat_v2/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode && kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (kDebugMode && kIsWeb) {
    await FirebaseAuth.instance.setSettings(
      appVerificationDisabledForTesting: true,
    );
    AuthFlowLogger.log(
      'web debug -> FirebaseAuth.setSettings(appVerificationDisabledForTesting: true) '
      'for Console test phone authentication',
    );
  }

  runApp(const ShaxsiyAdvokatApp());
}

class ShaxsiyAdvokatApp extends StatelessWidget {
  const ShaxsiyAdvokatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Shaxsiy Advokat',
        home: const SplashPage(),
      ),
    );
  }
}
