/// Configuración leída en tiempo de compilación con
/// `--dart-define-from-file=env.json` (ver env.example.json).
class Env {
  Env._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get configurado =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// API de clima gratuita, sin llave.
  static const String openMeteoUrl = 'https://api.open-meteo.com/v1/forecast';

  /// URL inválida a propósito para la prueba "Falla de la API del clima".
  static const String openMeteoUrlRota =
      'https://api.open-meteo.com/v1/no-existe';

  static const Duration intervaloPosicion = Duration(seconds: 15);
  static const int segundosCuentaRegresiva = 20;
  static const String paqueteApp = 'ec.cnt.cnt_routes';
}
