import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/inference_service.dart';
import '../theme/app_theme.dart';
import 'map_screen.dart';

/// Login SIMULADO — sem servidor. Qualquer e-mail e senha preenchidos entram;
/// a sessão fica guardada localmente (AuthService) para pular esta tela na
/// próxima abertura do app. Ver também a nota na tela "Sobre".
class LoginScreen extends StatefulWidget {
  final InferenceService inferenceService;
  const LoginScreen({super.key, required this.inferenceService});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _auth = AuthService();
  bool _obscure = true;
  String? _error;

  Future<void> _enter() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Preencha e-mail e senha.');
      return;
    }
    setState(() => _error = null);
    await _auth.login(email);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MapScreen(inferenceService: widget.inferenceService),
      ),
    );
  }

  void _notAvailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature não está disponível neste protótipo.')),
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.graphic_eq, size: 64, color: AppColors.accent),
                const SizedBox(height: 12),
                Text(
                  'Anuros do Cerrado',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'E-mail'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Color(0xFFE2735B))),
                ],
                const SizedBox(height: 24),
                FilledButton(onPressed: _enter, child: const Text('Entrar')),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _notAvailable('Recuperação de senha'),
                  child: const Text('Esqueci a senha'),
                ),
                TextButton(
                  onPressed: _enter,
                  child: const Text('Criar conta'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Protótipo: login de interface, sem servidor. Qualquer e-mail e '
                  'senha preenchidos entram no app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
