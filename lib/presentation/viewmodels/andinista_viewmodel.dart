import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../core/config/env.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/otros.dart';
import '../../domain/entities/posicion.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/repositorios.dart';
import '../../domain/usecases/detector_caida.dart';
import '../../domain/usecases/protocolo_caida.dart';

enum ResultadoCaida { ninguno, bien, alertaEnviada }

/// Estado y lógica de la pantalla del andinista: sensor, caídas y posiciones.
class AndinistaViewModel extends ChangeNotifier {
  AndinistaViewModel({
    required this.usuario,
    required SensorRepository sensor,
    required UbicacionRepository ubicacion,
    required PosicionRepository posiciones,
    required EventoRepository eventos,
    required LogRepository logs,
    required ProtocoloCaida protocolo,
    DetectorCaida? detector,
  })  : _sensor = sensor,
        _ubicacion = ubicacion,
        _posiciones = posiciones,
        _eventos = eventos,
        _logs = logs,
        _protocolo = protocolo,
        _detector = detector ?? DetectorCaida();

  final Usuario usuario;
  final SensorRepository _sensor;
  final UbicacionRepository _ubicacion;
  final PosicionRepository _posiciones;
  final EventoRepository _eventos;
  final LogRepository _logs;
  final ProtocoloCaida _protocolo;
  final DetectorCaida _detector;

  StreamSubscription<LecturaAcelerometro>? _subSensor;
  Timer? _timerPosicion;
  Timer? _timerCuenta;
  bool _activo = false;
  bool _modoSensorRegistrado = false;

  // --- Sensor ---
  LecturaAcelerometro? lectura;
  final _historial = ListQueue<double>();
  List<double> get historialG => _historial.toList();
  double picoG = 0;

  // --- Ubicación ---
  EstadoPermiso? estadoPermiso;
  Posicion? ultimaPosicion;
  DateTime? ultimoEnvio;
  int posicionesEnviadas = 0;
  String? errorUbicacion;
  bool get rastreando => _timerPosicion != null;
  int get segundosIntervalo => Env.intervaloPosicion.inSeconds;

  // --- Caída ---
  int? segundosRestantes;
  bool caidaSimulada = false;
  ResultadoCaida resultado = ResultadoCaida.ninguno;
  bool get cuentaEnCurso => segundosRestantes != null;

  Future<void> iniciar() async {
    if (_activo) return;
    _activo = true;
    _subSensor = _sensor.lecturas().listen(_alLeer);
    estadoPermiso = await _ubicacion.estadoPermiso();
    notifyListeners();
    if (estadoPermiso == EstadoPermiso.concedido) {
      _iniciarRastreo();
    } else {
      await solicitarPermiso();
    }
  }

  void _alLeer(LecturaAcelerometro l) {
    if (!_activo) return;
    lectura = l;
    _historial.addLast(l.enG);
    while (_historial.length > 80) {
      _historial.removeFirst();
    }
    if (l.enG > picoG) picoG = l.enG;
    if (!_modoSensorRegistrado) {
      _modoSensorRegistrado = true;
      _logs.registrar('sensor',
          'Acelerómetro en modo ${l.esReal ? 'REAL' : 'FICTICIO (simulado)'}',
          usuarioId: usuario.id);
    }
    if (_detector.procesar(l) && !cuentaEnCurso) {
      _iniciarCuenta(simulada: false);
    }
    notifyListeners();
  }

  // ---------------- Permisos y posiciones ----------------

  Future<void> solicitarPermiso() async {
    final antes = estadoPermiso;
    estadoPermiso = await _ubicacion.solicitarPermiso();
    notifyListeners();
    if (estadoPermiso == EstadoPermiso.concedido) {
      if (antes != EstadoPermiso.concedido) {
        _eventos
            .registrar(tipo: TipoEvento.permisoConcedido, usuarioId: usuario.id)
            .catchError((_) {});
      }
      _iniciarRastreo();
    } else {
      _eventos
          .registrar(
              tipo: TipoEvento.permisoDenegado,
              usuarioId: usuario.id,
              detalle: estadoPermiso!.name)
          .catchError((_) {});
      _logs.registrar('ubicacion',
          'Permiso de ubicación no disponible: ${estadoPermiso!.name}',
          nivel: NivelLog.aviso, usuarioId: usuario.id);
    }
  }

  Future<void> abrirAjustes() => estadoPermiso == EstadoPermiso.servicioApagado
      ? _ubicacion.abrirAjustesUbicacion()
      : _ubicacion.abrirAjustesApp();

  /// Se llama al volver a la app (por si concedió el permiso en Ajustes).
  Future<void> revisarPermiso() async {
    if (!_activo || rastreando) return;
    estadoPermiso = await _ubicacion.estadoPermiso();
    if (estadoPermiso == EstadoPermiso.concedido) _iniciarRastreo();
    notifyListeners();
  }

  void _iniciarRastreo() {
    if (!_activo || _timerPosicion != null) return;
    _logs.registrar('ubicacion',
        'Inicia envío de posiciones cada ${Env.intervaloPosicion.inSeconds} s',
        usuarioId: usuario.id);
    _timerPosicion =
        Timer.periodic(Env.intervaloPosicion, (_) => _enviarPosicion());
    _enviarPosicion();
    notifyListeners();
  }

  Future<void> _enviarPosicion() async {
    if (!_activo) return;
    try {
      final p = await _ubicacion.posicionActual();
      if (!_activo) return;
      ultimaPosicion = p;
      await _posiciones.guardar(usuario.id, p);
      ultimoEnvio = DateTime.now();
      posicionesEnviadas++;
      errorUbicacion = null;
    } on FallaDominio catch (e) {
      errorUbicacion = e.mensaje;
      _logs.registrar('ubicacion', e.mensaje,
          nivel: NivelLog.error, usuarioId: usuario.id);
    }
    if (_activo) notifyListeners();
  }

  // ---------------- Protocolo de caída ----------------

  void simularCaida() {
    if (cuentaEnCurso) return;
    _iniciarCuenta(simulada: true);
  }

  void _iniciarCuenta({required bool simulada}) {
    caidaSimulada = simulada;
    resultado = ResultadoCaida.ninguno;
    segundosRestantes = Env.segundosCuentaRegresiva;
    _protocolo
        .posibleCaida(usuario, ultimaPosicion, simulada: simulada)
        .catchError((_) {});
    _timerCuenta?.cancel();
    _timerCuenta = Timer.periodic(const Duration(seconds: 1), (t) {
      final s = (segundosRestantes ?? 0) - 1;
      if (s <= 0) {
        t.cancel();
        _sinRespuesta();
      } else {
        segundosRestantes = s;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  Future<void> estoyBien() async {
    final restantes = segundosRestantes ?? 0;
    _timerCuenta?.cancel();
    segundosRestantes = null;
    resultado = ResultadoCaida.bien;
    notifyListeners();
    await _protocolo
        .estoyBien(usuario, ultimaPosicion, restantes)
        .catchError((_) {});
  }

  Future<void> _sinRespuesta() async {
    segundosRestantes = null;
    resultado = ResultadoCaida.alertaEnviada;
    notifyListeners();
    Posicion? p = ultimaPosicion;
    try {
      p = await _ubicacion.posicionActual();
      ultimaPosicion = p;
    } catch (_) {}
    await _protocolo.sinRespuesta(usuario, p).catchError((_) {});
  }

  void limpiarResultado() {
    resultado = ResultadoCaida.ninguno;
    notifyListeners();
  }

  /// Detiene sensor, cuenta regresiva y envío de posiciones (botón Salir).
  void detener() {
    if (!_activo) return;
    _activo = false;
    _timerPosicion?.cancel();
    _timerPosicion = null;
    _timerCuenta?.cancel();
    _timerCuenta = null;
    _subSensor?.cancel();
    _subSensor = null;
    _logs.registrar('ubicacion',
        'Se detuvo el envío de posiciones ($posicionesEnviadas enviadas)',
        usuarioId: usuario.id);
  }

  @override
  void dispose() {
    detener();
    super.dispose();
  }
}
