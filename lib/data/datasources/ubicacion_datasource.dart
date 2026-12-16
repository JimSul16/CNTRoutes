import 'package:geolocator/geolocator.dart';

import '../../domain/entities/posicion.dart';
import '../../domain/repositories/repositorios.dart';

/// Envoltura de geolocator (GPS del teléfono).
class UbicacionDataSource {
  Future<EstadoPermiso> estado() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return EstadoPermiso.servicioApagado;
    }
    return _mapear(await Geolocator.checkPermission());
  }

  Future<EstadoPermiso> solicitar() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return EstadoPermiso.servicioApagado;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return _mapear(p);
  }

  Future<Posicion> actual() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return _aPosicion(p);
    } catch (_) {
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null) return _aPosicion(ultima);
      throw const FallaDominio('No se pudo obtener la ubicación (sin señal GPS).');
    }
  }

  Future<void> abrirAjustesApp() => Geolocator.openAppSettings();
  Future<void> abrirAjustesUbicacion() => Geolocator.openLocationSettings();

  Posicion _aPosicion(Position p) => Posicion(
        latitud: p.latitude,
        longitud: p.longitude,
        precision: p.accuracy,
        altitud: p.altitude,
        creadoEn: p.timestamp,
      );

  EstadoPermiso _mapear(LocationPermission p) => switch (p) {
        LocationPermission.always ||
        LocationPermission.whileInUse =>
          EstadoPermiso.concedido,
        LocationPermission.deniedForever => EstadoPermiso.denegadoPermanente,
        _ => EstadoPermiso.denegado,
      };
}
