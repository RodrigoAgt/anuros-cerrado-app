import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/inference_service.dart';
import '../theme/app_theme.dart';
import 'map_screen.dart';

/// Login SIMULADO — sem servidor. Qualquer e-mail e senha preenchidos entram;
/// a sessão vale só enquanto o app está aberto: ao reiniciar, ele volta a
/// esta tela. Ver também a nota na tela "Sobre".
class LoginScreen extends StatefulWidget {
  final InferenceService inferenceService;
  const LoginScreen({super.key, required this.inferenceService});

  /// Cria o estado da tela.
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ── Controladores e estado ─────────────────────────────────────────────────
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _auth = AuthService();
  bool _obscure = true;
  String? _error;

  // ── Ciclo de vida ──────────────────────────────────────────────────────────

  /// Libera os controladores dos campos ao sair da tela.
  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Ações ──────────────────────────────────────────────────────────────────

  /// Exige e-mail e senha preenchidos, registra a sessão local e troca
  /// esta tela pelo Mapa. Se faltar algum campo, mostra a mensagem de erro.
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

  /// Mostra ou oculta o texto digitado no campo de senha.
  void _toggleObscure() {
    setState(() => _obscure = !_obscure);
  }

  /// Avisa, numa faixa temporária, que [feature] não existe neste protótipo.
  void _notAvailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature não está disponível neste protótipo.')),
    );
  }

  // ── Interface ──────────────────────────────────────────────────────────────

  /// Ícone e nome do app, no topo da tela.
  List<Widget> _buildHeader(BuildContext context) {
    return [
      Icon(Icons.graphic_eq, size: 64, color: AppColors.accent),
      const SizedBox(height: 12),
      Text(
        'Anuros do Cerrado',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
    ];
  }

  /// Campo de e-mail.
  Widget _buildEmailField() {
    return TextField(
      controller: _emailCtrl,
      keyboardType: TextInputType.emailAddress,
      decoration: const InputDecoration(labelText: 'E-mail'),
    );
  }

  /// Campo de senha, com botão para mostrar ou ocultar o texto.
  Widget _buildPasswordField() {
    return TextField(
      controller: _passCtrl,
      obscureText: _obscure,
      decoration: InputDecoration(
        labelText: 'Senha',
        suffixIcon: IconButton(
          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: _toggleObscure,
        ),
      ),
    );
  }

  /// Mensagem de erro abaixo da senha; lista vazia quando não há erro.
  List<Widget> _buildError() {
    if (_error == null) return const [];
    return [
      const SizedBox(height: 8),
      Text(_error!, style: const TextStyle(color: Color(0xFFE2735B))),
    ];
  }

  /// Botões: "Entrar" e os links "Esqueci a senha" (indisponível) e
  /// "Criar conta" (entra do mesmo jeito, por ser um login simulado).
  List<Widget> _buildButtons() {
    return [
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
    ];
  }

  /// Nota no rodapé avisando que o login é só de interface.
  Widget _buildPrototypeNote() {
    return const Text(
      'Protótipo: login de interface, sem servidor. Qualquer e-mail e '
      'senha preenchidos entram no app.',
      textAlign: TextAlign.center,
      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
    );
  }

  /// Monta a tela: cabeçalho, campos, erro, botões e a nota do protótipo,
  /// centralizados e rolável em telas pequenas.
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
                ..._buildHeader(context),
                const SizedBox(height: 32),
                _buildEmailField(),
                const SizedBox(height: 16),
                _buildPasswordField(),
                ..._buildError(),
                const SizedBox(height: 24),
                ..._buildButtons(),
                const SizedBox(height: 16),
                _buildPrototypeNote(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
