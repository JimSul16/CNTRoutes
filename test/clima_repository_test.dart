import 'dart:convert';
import 'dart:io';

import 'package:cnt_routes/core/config/env.dart';
import 'package:cnt_routes/data/datasources/open_meteo_datasource.dart';
import 'package:cnt_routes/data/repositories/dispositivo_repositories.dart';
import 'package:cnt_routes/domain/repositories/repositorios.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final respuestaOk = jsonEncode({
    'current': {
      'time': '2026-12-16T10:00',
      'temperature_2m': -4.3,
      'apparent_temperature': -11.0,
      'wind_speed_10m': 38.5,
      'wind_direction_10m': 250,
      'wind_gusts_10m': 61.0,
      'weather_code': 71,
    }
  });

  test('consulta de clima devuelve temperatura y viento', () async {
    Uri? pedida;
    final repo = ClimaRepositoryImpl(OpenMeteoDataSource(
      cliente: MockClient((req) async {
        pedida = req.url;
        return http.Response(respuestaOk, 200);
      }),
    ));
    final c = await repo.consultar(-1.4795, -78.8132);
    expect(c.temperatura, -4.3);
    expect(c.viento, 38.5);
    expect(c.puntoCardinal, 'O');
    expect(c.descripcion, 'Nieve');
    expect(pedida!.queryParameters['latitude'], '-1.47950');
    expect(pedida.toString(), startsWith(Env.openMeteoUrl));
  });

  test('falla HTTP de la API se convierte en FallaDominio legible', () async {
    final repo = ClimaRepositoryImpl(OpenMeteoDataSource(
      cliente: MockClient((_) async => http.Response('{"error":true}', 404)),
    ));
    expect(
      () => repo.consultar(0, 0),
      throwsA(isA<FallaDominio>()
          .having((e) => e.mensaje, 'mensaje', contains('HTTP 404'))),
    );
  });

  test('sin red se informa "Sin conexión"', () async {
    final repo = ClimaRepositoryImpl(OpenMeteoDataSource(
      cliente: MockClient((_) async => throw const SocketException('offline')),
    ));
    expect(
      () => repo.consultar(0, 0),
      throwsA(isA<FallaDominio>()
          .having((e) => e.mensaje, 'mensaje', contains('Sin conexión'))),
    );
  });

  test('modo "forzar falla" usa la URL inválida', () async {
    Uri? pedida;
    final repo = ClimaRepositoryImpl(OpenMeteoDataSource(
      cliente: MockClient((req) async {
        pedida = req.url;
        return http.Response('not found', 404);
      }),
    ))
      ..simularFalla = true;
    await expectLater(repo.consultar(0, 0), throwsA(isA<FallaDominio>()));
    expect(pedida.toString(), startsWith(Env.openMeteoUrlRota));
  });
}
