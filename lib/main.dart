import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'services/inference_service.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

/// Ponto de entrada: carrega o modelo, encerra qualquer sessão guardada
/// (o app sempre abre na tela de Login) e inicia o app.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final inference = InferenceService();
  await inference.init();
  await AuthService().logout();
  runApp(AnuraApp(inferenceService: inference));
}

/// Raiz do app: define título, tema escuro e a primeira tela (Login), e
/// repassa o serviço de inferência às telas que precisam dele.
class AnuraApp extends StatelessWidget {
  final InferenceService inferenceService;

  const AnuraApp({super.key, required this.inferenceService});

  /// Monta o MaterialApp, sempre no tema escuro e sem a faixa de debug.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Anura Cerrado',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: LoginScreen(inferenceService: inferenceService),
    );
  }
}
