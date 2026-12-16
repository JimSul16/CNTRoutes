/// Entidades pequeñas: log del sistema, refugio, clima y lectura del sensor.
library;

import 'dart:math' as math;

enum NivelLog { info, aviso, error }

class LogSistema {
  const LogSistema({
    required this.id,
    required this.nivel,
    required this.origen,
    required this.mensaje,
    required this.creadoEn,
    this.usuarioId,
  });

  final String id;
  final NivelLog nivel;
  final String origen;
  final String mensaje;
  final DateTime creadoEn;
  final String? usuarioId;

  factory LogSistema.desdeMapa(Map<String, dynamic> m) => LogSistema(
        id: m['id'].toString(),
        nivel: NivelLog.values.firstWhere((n) => n.name == m['nivel'],
            orElse: () => NivelLog.info),
        origen: (m['origen'] ?? '') as String,
        mensaje: (m['mensaje'] ?? '') as String,
        usuarioId: m['usuario_id'] as String?,
        creadoEn: DateTime.parse(m['creado_en'] as String).toLocal(),
      );
}

class Refugio {
  const Refugio({
    required this.nombre,
    required this.montana,
    required this.latitud,
    required this.longitud,
    required this.altitud,
  });

  final String nombre;
  final String montana;
  final double latitud;
  final double longitud;
  final int altitud;

  factory Refugio.desdeMapa(Map<String, dynamic> m) => Refugio(
        nombre: m['nombre'] as String,
        montana: (m['montana'] ?? '') as String,
        latitud: (m['latitud'] as num).toDouble(),
        longitud: (m['longitud'] as num).toDouble(),
        altitud: (m['altitud_m'] as num?)?.toInt() ?? 0,
      );
}

class Clima {
  const Clima({
    required this.temperatura,
    required this.sensacion,
    required this.viento,
    required this.rafagas,
    required this.direccionViento,
    required this.codigo,
    required this.hora,
    required this.latitud,
    required this.longitud,
  });

  final double temperatura;
  final double sensacion;
  final double viento; // km/h
  final double rafagas; // km/h
  final double direccionViento; // grados
  final int codigo; // WMO
  final DateTime hora;
  final double latitud;
  final double longitud;

  String get descripcion => switch (codigo) {
        0 => 'Despejado',
        1 || 2 => 'Parcialmente nublado',
        3 => 'Nublado',
        45 || 48 => 'Niebla',
        51 || 53 || 55 || 56 || 57 => 'Llovizna',
        61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => 'Lluvia',
        71 || 73 || 75 || 77 || 85 || 86 => 'Nieve',
        95 || 96 || 99 => 'Tormenta eléctrica',
        _ => 'Condición $codigo',
      };

  String get puntoCardinal {
    const puntos = ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'];
    return puntos[((direccionViento % 360) / 45).round() % 8];
  }
}

class LecturaAcelerometro {
  const LecturaAcelerometro({
    required this.x,
    required this.y,
    required this.z,
    required this.esReal,
    required this.instante,
  });

  final double x;
  final double y;
  final double z;

  /// true = sensor físico del teléfono; false = datos ficticios (simulados).
  final bool esReal;
  final DateTime instante;

  double get magnitud => math.sqrt(x * x + y * y + z * z);
  double get enG => magnitud / 9.80665;
}
