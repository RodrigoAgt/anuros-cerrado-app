import 'package:shared_preferences/shared_preferences.dart';

/// Login SIMULADO — não existe servidor nem validação de credenciais.
/// Qualquer e-mail e senha preenchidos são aceitos; a "sessão" é só o
/// e-mail guardado localmente para pular a tela de login na próxima
/// abertura do app. Isto é um protótipo para fins do TCC, não um sistema
/// de autenticação real.
class AuthService {
  static const _emailKey = 'anura_session_email';

  Future<void> login(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, email);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
  }

  Future<String?> currentEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  Future<bool> isLoggedIn() async => (await currentEmail()) != null;
}
