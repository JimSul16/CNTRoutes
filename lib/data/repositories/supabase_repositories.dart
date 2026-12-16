import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/evento.dart';
import '../../domain/entities/mensaje.dart';
import '../../domain/entities/otros.dart';
import '../../domain/entities/posicion.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/repositorios.dart';

/// Implementaciones con Supabase (Postgres + Realtime). No se usa Supabase Auth:
/// la sesión se valida con la función RPC `iniciar_sesion`.

class SesionRepositorySupabase implements SesionRepository {
  SesionRepositorySupabase(this._db);
  final SupabaseClient _db;

  @override
  Future<Usuario> iniciarSesion(String usuarioId, String pin) async {
    try {
      final filas = await _db.rpc('iniciar_sesion',
          params: {'p_usuario': usuarioId, 'p_pin': pin}) as List<dynamic>;
      if (filas.isEmpty) {
        throw const FallaDominio('Usuario o PIN incorrectos.');
      }
      final f = filas.first as Map<String, dynamic>;
      return Usuario(
        id: f['id'] as String,
        nombre: f['nombre'] as String,
        rol: Rol.desdeId(f['rol'] as String),
      );
    } on FallaDominio {
      rethrow;
    } catch (e) {
      throw FallaDominio('No se pudo conectar con Supabase: $e');
    }
  }
}

class ChatRepositorySupabase implements ChatRepository {
  ChatRepositorySupabase(this._db);
  final SupabaseClient _db;

  @override
  Stream<List<Mensaje>> escucharMensajes() => _db
      .from('mensajes')
      .stream(primaryKey: ['id'])
      .order('creado_en', ascending: false)
      .limit(200)
      .map((filas) => filas.map(Mensaje.desdeMapa).toList()
        ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn)));

  @override
  Future<void> enviar({
    required Usuario autor,
    required String contenido,
    TipoMensaje tipo = TipoMensaje.texto,
  }) async {
    try {
      await _db.from('mensajes').insert({
        'usuario_id': autor.id,
        'rol': autor.rol.id,
        'contenido': contenido,
        'tipo': tipo.name,
      });
    } catch (e) {
      throw FallaDominio('No se pudo enviar el mensaje: $e');
    }
  }
}

class PosicionRepositorySupabase implements PosicionRepository {
  PosicionRepositorySupabase(this._db);
  final SupabaseClient _db;

  @override
  Future<void> guardar(String usuarioId, Posicion p) async {
    try {
      await _db.from('posiciones').insert({
        'usuario_id': usuarioId,
        'latitud': p.latitud,
        'longitud': p.longitud,
        'precision_m': p.precision,
        'altitud': p.altitud,
      });
    } catch (e) {
      throw FallaDominio('No se pudo guardar la posición: $e');
    }
  }

  @override
  Stream<Posicion?> escucharUltima(String usuarioId) => _db
      .from('posiciones')
      .stream(primaryKey: ['id'])
      .eq('usuario_id', usuarioId)
      .order('creado_en', ascending: false)
      .limit(1)
      .map((f) => f.isEmpty ? null : Posicion.desdeMapa(f.first));

  @override
  Future<List<Posicion>> recorrido(String usuarioId, {int limite = 40}) async {
    final filas = await _db
        .from('posiciones')
        .select()
        .eq('usuario_id', usuarioId)
        .order('creado_en', ascending: false)
        .limit(limite);
    return filas.map(Posicion.desdeMapa).toList().reversed.toList();
  }
}

class EventoRepositorySupabase implements EventoRepository {
  EventoRepositorySupabase(this._db);
  final SupabaseClient _db;

  @override
  Future<void> registrar({
    required TipoEvento tipo,
    required String usuarioId,
    Posicion? posicion,
    String? detalle,
  }) async {
    try {
      await _db.from('eventos').insert({
        'tipo': tipo.id,
        'usuario_id': usuarioId,
        'latitud': posicion?.latitud,
        'longitud': posicion?.longitud,
        'detalle': detalle,
      });
    } catch (e) {
      throw FallaDominio('No se pudo guardar el evento: $e');
    }
  }

  @override
  Stream<List<Evento>> escucharEventos() => _db
      .from('eventos')
      .stream(primaryKey: ['id'])
      .order('creado_en', ascending: false)
      .limit(60)
      .map((f) => f.map(Evento.desdeMapa).toList()
        ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn)));

  @override
  Future<void> marcarAtendido(String eventoId) async {
    await _db.from('eventos').update({'atendido': true}).eq('id', eventoId);
  }
}

class LogRepositorySupabase implements LogRepository {
  LogRepositorySupabase(this._db);
  final SupabaseClient _db;

  @override
  Future<void> registrar(
    String origen,
    String mensaje, {
    NivelLog nivel = NivelLog.info,
    String? usuarioId,
  }) async {
    debugPrint('[${nivel.name.toUpperCase()}][$origen] $mensaje');
    try {
      await _db.from('logs').insert({
        'nivel': nivel.name,
        'origen': origen,
        'mensaje': mensaje,
        'usuario_id': usuarioId,
      });
    } catch (e) {
      debugPrint('No se pudo guardar el log: $e');
    }
  }

  @override
  Stream<List<LogSistema>> escucharLogs() => _db
      .from('logs')
      .stream(primaryKey: ['id'])
      .order('creado_en', ascending: false)
      .limit(80)
      .map((f) => f.map(LogSistema.desdeMapa).toList()
        ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn)));
}

class RefugioRepositorySupabase implements RefugioRepository {
  RefugioRepositorySupabase(this._db);
  final SupabaseClient _db;

  /// Respaldo local por si la tabla aún no tiene datos (coordenadas aproximadas).
  static const _respaldo = [
    Refugio(nombre: 'Refugio Whymper', montana: 'Chimborazo', latitud: -1.4795, longitud: -78.8132, altitud: 5000),
    Refugio(nombre: 'Refugio Carrel', montana: 'Chimborazo', latitud: -1.4872, longitud: -78.8203, altitud: 4850),
    Refugio(nombre: 'Refugio José Rivas', montana: 'Cotopaxi', latitud: -0.6640, longitud: -78.4390, altitud: 4864),
    Refugio(nombre: 'Refugio Nuevos Horizontes', montana: 'Iliniza', latitud: -0.6680, longitud: -78.7150, altitud: 4740),
    Refugio(nombre: 'Refugio Ruales-Oleas-Berge', montana: 'Cayambe', latitud: 0.0130, longitud: -77.9970, altitud: 4600),
  ];

  @override
  Future<List<Refugio>> obtenerRefugios() async {
    try {
      final filas = await _db.from('refugios').select().order('nombre');
      final lista = filas.map(Refugio.desdeMapa).toList();
      return lista.isEmpty ? _respaldo : lista;
    } catch (_) {
      return _respaldo;
    }
  }
}
