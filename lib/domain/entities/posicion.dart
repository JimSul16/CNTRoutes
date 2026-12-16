class Posicion {
  const Posicion({
    required this.latitud,
    required this.longitud,
    this.precision,
    this.altitud,
    this.usuarioId,
    DateTime? creadoEn,
  }) : _creadoEn = creadoEn;

  final double latitud;
  final double longitud;
  final double? precision;
  final double? altitud;
  final String? usuarioId;
  final DateTime? _creadoEn;

  DateTime get creadoEn => _creadoEn ?? DateTime.now();

  factory Posicion.desdeMapa(Map<String, dynamic> m) => Posicion(
        latitud: (m['latitud'] as num).toDouble(),
        longitud: (m['longitud'] as num).toDouble(),
        precision: (m['precision_m'] as num?)?.toDouble(),
        altitud: (m['altitud'] as num?)?.toDouble(),
        usuarioId: m['usuario_id'] as String?,
        creadoEn: DateTime.parse(m['creado_en'] as String).toLocal(),
      );

  String get texto =>
      '${latitud.toStringAsFixed(5)}, ${longitud.toStringAsFixed(5)}';
}
