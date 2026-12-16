import 'package:flutter/foundation.dart';

import '../../domain/entities/evento.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/repositorios.dart';

class SesionViewModel extends ChangeNotifier {
  SesionViewModel({
    required SesionRepository sesion,
    required EventoRepository eventos,
    required LogRepository logs,
  })  : _sesion = sesion,
        _eventos = eventos,
        _logs = logs;

  final SesionRepository _sesion;
  final EventoRepository _eventos;
  final LogRepository _logs;

  Usuario? _usuario;
  bool _cargando = false;
  String? _error;

  Usuario? get usuario => _usuario;
  bool get cargando => _cargando;
  String? get error => _error;

  Future<bool> iniciarSesion(Rol rol, String pin) async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      final u = await _sesion.iniciarSesion(rol.id, pin.trim());
      if (u.rol != rol) throw const FallaDominio('El usuario no tiene ese rol.');
      _usuario = u;
      await _eventos
          .registrar(tipo: TipoEvento.ingreso, usuarioId: u.id,
              detalle: 'Ingreso como ${rol.etiqueta}')
          .catchError((_) {});
      _logs.registrar('sesion', '${u.nombre} ingresó como ${rol.etiqueta}',
          usuarioId: u.id);
      return true;
    } on FallaDominio catch (e) {
      _error = e.mensaje;
      _logs.registrar('sesion', 'Ingreso fallido como ${rol.etiqueta}: ${e.mensaje}');
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  /// Los viewmodels de cada rol ya se detuvieron al desmontarse su pantalla.
  Future<void> cerrarSesion() async {
    final u = _usuario;
    _usuario = null;
    notifyListeners();
    if (u == null) return;
    await _eventos
        .registrar(tipo: TipoEvento.salida, usuarioId: u.id,
            detalle: u.rol == Rol.andinista
                ? 'Salió; se detuvo el envío de posiciones'
                : 'Salió del panel de rescate')
        .catchError((_) {});
    _logs.registrar('sesion', '${u.nombre} cerró sesión', usuarioId: u.id);
  }
}
