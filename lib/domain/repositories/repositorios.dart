/// Contratos de la capa de dominio. La interfaz (presentation) solo conoce
/// estas abstracciones; las implementaciones viven en `data/`.
library;

import '../entities/evento.dart';
import '../entities/mensaje.dart';
import '../entities/otros.dart';
import '../entities/posicion.dart';
import '../entities/usuario.dart';

class FallaDominio implements Exception {
  const FallaDominio(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

abstract class SesionRepository {
  /// Valida usuario + PIN contra Supabase (RPC `iniciar_sesion`).
  Future<Usuario> iniciarSesion(String usuarioId, String pin);
}

abstract class ChatRepository {
  Stream<List<Mensaje>> escucharMensajes();
  Future<void> enviar({
    required Usuario autor,
    required String contenido,
    TipoMensaje tipo = TipoMensaje.texto,
  });
}

abstract class PosicionRepository {
  Future<void> guardar(String usuarioId, Posicion posicion);
  Stream<Posicion?> escucharUltima(String usuarioId);
  Future<List<Posicion>> recorrido(String usuarioId, {int limite = 40});
}

abstract class EventoRepository {
  Future<void> registrar({
    required TipoEvento tipo,
    required String usuarioId,
    Posicion? posicion,
    String? detalle,
  });
  Stream<List<Evento>> escucharEventos();
  Future<void> marcarAtendido(String eventoId);
}

abstract class LogRepository {
  /// Nunca lanza: un log que falla no debe romper la app.
  Future<void> registrar(
    String origen,
    String mensaje, {
    NivelLog nivel = NivelLog.info,
    String? usuarioId,
  });
  Stream<List<LogSistema>> escucharLogs();
}

abstract class RefugioRepository {
  Future<List<Refugio>> obtenerRefugios();
}

abstract class ClimaRepository {
  /// Si [simularFalla] es true, consulta una URL inválida para probar errores.
  bool get simularFalla;
  set simularFalla(bool valor);
  Future<Clima> consultar(double latitud, double longitud);
}

abstract class SensorRepository {
  Stream<LecturaAcelerometro> lecturas();
}

enum EstadoPermiso { concedido, denegado, denegadoPermanente, servicioApagado }

abstract class UbicacionRepository {
  Future<EstadoPermiso> estadoPermiso();
  Future<EstadoPermiso> solicitarPermiso();
  Future<Posicion> posicionActual();
  Future<void> abrirAjustesApp();
  Future<void> abrirAjustesUbicacion();
}
