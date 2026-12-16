import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/datasources/acelerometro_datasource.dart';
import '../../data/datasources/open_meteo_datasource.dart';
import '../../data/datasources/ubicacion_datasource.dart';
import '../../data/repositories/dispositivo_repositories.dart';
import '../../data/repositories/supabase_repositories.dart';
import '../../domain/repositories/repositorios.dart';
import '../../domain/usecases/protocolo_caida.dart';

/// Contenedor de dependencias: aquí se conectan las implementaciones (data)
/// con los contratos (domain). La interfaz solo recibe contratos.
class Dependencias {
  Dependencias({
    required this.sesion,
    required this.chat,
    required this.posiciones,
    required this.eventos,
    required this.logs,
    required this.refugios,
    required this.clima,
    required this.sensor,
    required this.ubicacion,
  }) : protocoloCaida = ProtocoloCaida(eventos: eventos, chat: chat, logs: logs);

  factory Dependencias.produccion(SupabaseClient db) => Dependencias(
        sesion: SesionRepositorySupabase(db),
        chat: ChatRepositorySupabase(db),
        posiciones: PosicionRepositorySupabase(db),
        eventos: EventoRepositorySupabase(db),
        logs: LogRepositorySupabase(db),
        refugios: RefugioRepositorySupabase(db),
        clima: ClimaRepositoryImpl(OpenMeteoDataSource()),
        sensor: SensorRepositoryImpl(AcelerometroDataSource()),
        ubicacion: UbicacionRepositoryImpl(UbicacionDataSource()),
      );

  final SesionRepository sesion;
  final ChatRepository chat;
  final PosicionRepository posiciones;
  final EventoRepository eventos;
  final LogRepository logs;
  final RefugioRepository refugios;
  final ClimaRepository clima;
  final SensorRepository sensor;
  final UbicacionRepository ubicacion;
  final ProtocoloCaida protocoloCaida;
}
