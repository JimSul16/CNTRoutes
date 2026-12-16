enum Rol {
  andinista('andinista', 'Andinista'),
  rescatista('rescatista', 'Rescatista');

  const Rol(this.id, this.etiqueta);
  final String id;
  final String etiqueta;

  static Rol desdeId(String id) =>
      Rol.values.firstWhere((r) => r.id == id, orElse: () => Rol.andinista);
}

class Usuario {
  const Usuario({required this.id, required this.nombre, required this.rol});

  final String id;
  final String nombre;
  final Rol rol;
}
