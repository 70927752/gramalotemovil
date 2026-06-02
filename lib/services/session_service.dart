import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const _tokenKey = 'auth_token';

  // Guarda el token en el almacenamiento
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Obtiene el token del almacenamiento
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Elimina el token (para el cierre de sesión)
  static Future<void> deleteToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
