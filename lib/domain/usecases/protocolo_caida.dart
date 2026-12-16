import '../entities/evento.dart';
import '../entities/mensaje.dart';
import '../entities/otros.dart';
import '../entities/posicion.dart';
import '../entities/usuario.dart';
import '../repositories/repositorios.dart';

/// Caso de uso: qué se guarda en cada paso del protocolo de caída.
class ProtocoloCaida {
  ProtocoloCaida({
    required this.eventos,
    required this.chat,
    required this.logs,
  });

  final EventoRepository eventos;
  final ChatRepository chat;
  final LogRepository logs;

  Future<void> posibleCaida(Usuario u, Posicion? p, {required bool simulada}) async {
    await eventos.registrar(
      tipo: TipoEvento.posibleCaida,
      usuarioId: u.id,
      posicion: p,
      detalle: simulada ? 'Caída simulada con botón' : 'Detectada por acelerómetro',
    );
    await logs.registrar('caida',
        'Posible caída (${simulada ? 'simulada' : 'sensor'}). Inicia cuenta regresiva.',
        nivel: NivelLog.aviso, usuarioId: u.id);
  }

  /// El andinista respondió "Estoy bien": NO se avisa al rescatista.
  Future<void> estoyBien(Usuario u, Posicion? p, int segundosRestantes) async {
    await eventos.registrar(
      tipo: TipoEvento.estoyBien,
      usuarioId: u.id,
      posicion: p,
      detalle: 'Respondió con $segundosRestantes s restantes',
    );
    await logs.registrar('caida', 'Andinista confirmó que está bien. Sin alerta.',
        usuarioId: u.id);
  }

  /// La cuenta llegó a cero: evento con posición + alerta en el chat.
  Future<void> sinRespuesta(Usuario u, Posicion? p) async {
    await eventos.registrar(
      tipo: TipoEvento.caidaSinRespuesta,
      usuarioId: u.id,
      posicion: p,
      detalle: 'Sin respuesta tras la cuenta regresiva',
    );
    final donde = p == null ? 'posición desconocida' : p.texto;
    await chat.enviar(
      autor: u,
      tipo: TipoMensaje.alerta,
      contenido:
          '⚠️ ALERTA: posible caída de ${u.nombre} sin respuesta. Última posición: $donde',
    );
    await logs.registrar('caida', 'Caída sin respuesta. Alerta enviada al rescatista.',
        nivel: NivelLog.error, usuarioId: u.id);
  }
}
