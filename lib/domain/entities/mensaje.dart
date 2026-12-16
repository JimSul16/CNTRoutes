enum TipoMensaje {
  texto,
  sistema,
  alerta;

  static TipoMensaje desdeTexto(String? v) => TipoMensaje.values
      .firstWhere((t) => t.name == v, orElse: () => TipoMensaje.texto);
}

class Mensaje {
  const Mensaje({
    required this.id,
    required this.usuarioId,
    required this.rol,
    required this.contenido,
    required this.tipo,
    required this.creadoEn,
  });

  final String id;
  final String usuarioId;
  final String rol;
  final String contenido;
  final TipoMensaje tipo;
  final DateTime creadoEn;

  factory Mensaje.desdeMapa(Map<String, dynamic> m) => Mensaje(
        id: m['id'].toString(),
        usuarioId: (m['usuario_id'] ?? '') as String,
        rol: (m['rol'] ?? '') as String,
        contenido: (m['contenido'] ?? '') as String,
        tipo: TipoMensaje.desdeTexto(m['tipo'] as String?),
        creadoEn: DateTime.parse(m['creado_en'] as String).toLocal(),
      );
}
