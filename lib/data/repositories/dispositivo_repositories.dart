import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/env.dart';
import '../../domain/entities/otros.dart';
import '../../domain/entities/posicion.dart';
import '../../domain/repositories/repositorios.dart';
import '../datasources/acelerometro_datasource.dart';
import '../datasources/open_meteo_datasource.dart';
import '../datasources/ubicacion_datasource.dart';

class SensorRepositoryImpl implements SensorRepository {
  SensorRepositoryImpl(this._fuente);
  final AcelerometroDataSource _fuente;

  @override
  Stream<LecturaAcelerometro> lecturas() => _fuente.lecturas();
}

class UbicacionRepositoryImpl implements UbicacionRepository {
  UbicacionRepositoryImpl(this._fuente);
  final UbicacionDataSource _fuente;

  @override
  Future<EstadoPermiso> estadoPermiso() => _fuente.estado();
  @override
  Future<EstadoPermiso> solicitarPermiso() => _fuente.solicitar();
  @override
  Future<Posicion> posicionActual() => _fuente.actual();
  @override
  Future<void> abrirAjustesApp() => _fuente.abrirAjustesApp();
  @override
  Future<void> abrirAjustesUbicacion() => _fuente.abrirAjustesUbicacion();
}

class ClimaRepositoryImpl implements ClimaRepository {
  ClimaRepositoryImpl(this._fuente);
  final OpenMeteoDataSource _fuente;

  @override
  bool simularFalla = false;

  @override
  Future<Clima> consultar(double latitud, double longitud) async {
    final url = simularFalla ? Env.openMeteoUrlRota : Env.openMeteoUrl;
    try {
      final json = await _fuente.actual(url, latitud, longitud);
      final c = json['current'] as Map<String, dynamic>;
      return Clima(
        temperatura: (c['temperature_2m'] as num).toDouble(),
        sensacion: (c['apparent_temperature'] as num).toDouble(),
        viento: (c['wind_speed_10m'] as num).toDouble(),
        rafagas: (c['wind_gusts_10m'] as num?)?.toDouble() ?? 0,
        direccionViento: (c['wind_direction_10m'] as num).toDouble(),
        codigo: (c['weather_code'] as num?)?.toInt() ?? -1,
        hora: DateTime.tryParse(c['time'] as String? ?? '') ?? DateTime.now(),
        latitud: latitud,
        longitud: longitud,
      );
    } on HttpStatusError catch (e) {
      throw FallaDominio(
          'El servicio de clima respondió con un error (HTTP ${e.codigo}).');
    } on TimeoutException {
      throw const FallaDominio('El servicio de clima no respondió a tiempo.');
    } on SocketException {
      throw const FallaDominio('Sin conexión con el servicio de clima.');
    } on http.ClientException {
      throw const FallaDominio('Sin conexión con el servicio de clima.');
    } catch (_) {
      throw const FallaDominio('La respuesta del clima no es válida.');
    }
  }
}
