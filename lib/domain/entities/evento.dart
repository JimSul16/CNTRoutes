/// Eventos destacados guardados en la tabla `eventos`.
enum TipoEvento {
  ingreso('Ingreso'),
  salida('Salida'),
  permisoConcedido('Permiso de ubicación concedido'),
  permisoDenegado('Permiso de ubicación denegado'),
  posibleCaida('Posible caída detectada'),
  estoyBien('El andinista está bien'),
  caidaSinRespuesta('Caída sin respuesta');

  const TipoEvento(this.etiqueta);
  final String etiqueta;

  String get id => switch (this) {
        TipoEvento.ingreso => 'ingreso',
        TipoEvento.salida => 'salida',
        TipoEvento.permisoConcedido => 'permiso_concedido',
        TipoEvento.permisoDenegado => 'permiso_denegado',
        TipoEvento.posibleCaida => 'posible_caida',
        TipoEvento.estoyBien => 'estoy_bien',
        TipoEvento.caidaSinRespuesta => 'caida_sin_respuesta',
      };

  static TipoEvento desdeId(String? id) => TipoEvento.values
      .firstWhere((t) => t.id == id, orElse: () => TipoEvento.ingreso);
}

class Evento {
  const Evento({
    required this.id,
    required this.tipo,
    required this.usuarioId,
    required this.creadoEn,
    this.latitud,
    this.longitud,
    this.detalle,
    this.atendido = false,
  });

  final String id;
  final TipoEvento tipo;
  final String usuarioId;
  final DateTime creadoEn;
  final double? latitud;
  final double? longitud;
  final String? detalle;
  final bool atendido;

  bool get esAlerta => tipo == TipoEvento.caidaSinRespuesta;

  factory Evento.desdeMapa(Map<String, dynamic> m) => Evento(
        id: m['id'].toString(),
        tipo: TipoEvento.desdeId(m['tipo'] as String?),
        usuarioId: (m['usuario_id'] ?? '') as String,
        creadoEn: DateTime.parse(m['creado_en'] as String).toLocal(),
        latitud: (m['latitud'] as num?)?.toDouble(),
        longitud: (m['longitud'] as num?)?.toDouble(),
        detalle: m['detalle'] as String?,
        atendido: (m['atendido'] ?? false) as bool,
      );
}
