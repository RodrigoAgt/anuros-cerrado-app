import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'services/inference_service.dart';
import 'screens/login_screen.dart';
import 'screens/map_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final inference = InferenceService();
  await inference.init();
  final loggedIn = await AuthService().isLoggedIn();
  runApp(AnuraApp(inferenceService: inference, startLoggedIn: loggedIn));
}

class AnuraApp extends StatelessWidget {
  final InferenceService inferenceService;
  final bool startLoggedIn;

  const AnuraApp({
    super.key,
    required this.inferenceService,
    required this.startLoggedIn,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Anura Cerrado',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: startLoggedIn
          ? MapScreen(inferenceService: inferenceService)
          : LoginScreen(inferenceService: inferenceService),
    );
  }
}
