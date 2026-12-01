import 'package:shared_preferences/shared_preferences.dart';

/// Login SIMULADO — não existe servidor nem validação de credenciais.
/// Qualquer e-mail e senha preenchidos são aceitos; a "sessão" é só o
/// e-mail guardado localmente enquanto o app está aberto (o app apaga a
/// sessão a cada abertura, então sempre começa no login). Isto é um protótipo para fins do TCC, não um sistema
/// de autenticação real.
class AuthService {
  static const _emailKey = 'anura_session_email';

  /// Registra a sessão guardando o [email] no armazenamento local.
  Future<void> login(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, email);
  }

  /// Encerra a sessão apagando o e-mail guardado.
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
  }

  /// E-mail da sessão atual, ou null se ninguém estiver logado.
  Future<String?> currentEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  /// Diz se há uma sessão guardada (usado para pular a tela de login).
  Future<bool> isLoggedIn() async => (await currentEmail()) != null;
}
