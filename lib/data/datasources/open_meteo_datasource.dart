import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cliente HTTP de Open-Meteo (tier gratuito, no requiere llave).
class OpenMeteoDataSource {
  OpenMeteoDataSource({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  Future<Map<String, dynamic>> actual(
    String baseUrl,
    double latitud,
    double longitud,
  ) async {
    final uri = Uri.parse(baseUrl).replace(queryParameters: {
      'latitude': latitud.toStringAsFixed(5),
      'longitude': longitud.toStringAsFixed(5),
      'current': 'temperature_2m,apparent_temperature,wind_speed_10m,'
          'wind_direction_10m,wind_gusts_10m,weather_code',
      'wind_speed_unit': 'kmh',
      'timezone': 'auto',
    });
    final r = await _cliente.get(uri).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) {
      throw HttpStatusError(r.statusCode);
    }
    return jsonDecode(r.body) as Map<String, dynamic>;
  }
}

class HttpStatusError implements Exception {
  const HttpStatusError(this.codigo);
  final int codigo;
}
