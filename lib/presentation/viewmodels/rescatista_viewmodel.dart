import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/evento.dart';
import '../../domain/entities/otros.dart';
import '../../domain/entities/posicion.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/repositorios.dart';

enum EstadoClima { inicial, cargando, listo, error }

/// Estado del rescatista: posición en vivo del andinista, alertas y clima.
class RescatistaViewModel extends ChangeNotifier {
  RescatistaViewModel({
    required this.usuario,
    required PosicionRepository posiciones,
    required EventoRepository eventos,
    required RefugioRepository refugios,
    required ClimaRepository clima,
    required LogRepository logs,
  })  : _posiciones = posiciones,
        _eventos = eventos,
        _refugios = refugios,
        _clima = clima,
        _logs = logs;

  static const idAndinista = 'andinista';

  final Usuario usuario;
  final PosicionRepository _posiciones;
  final EventoRepository _eventos;
  final RefugioRepository _refugios;
  final ClimaRepository _clima;
  final LogRepository _logs;

  StreamSubscription<Posicion?>? _subPos;
  StreamSubscription<List<Evento>>? _subEv;
  final Set<String> _alertasVistas = {};

  Posicion? posicionAndinista;
  final List<Posicion> recorrido = [];
  List<Refugio> refugios = const [];
  List<Evento> eventos = const [];
  String? errorTiempoReal;
  bool seguir = true;

  /// Alerta pendiente (caída sin respuesta no atendida).
  Evento? alertaActiva;

  /// Se incrementa cada vez que llega una alerta nueva (para animar/vibrar).
  int contadorAlertasNuevas = 0;

  EstadoClima estadoClima = EstadoClima.inicial;
  Clima? clima;
  String? errorClima;
  bool get simularFallaClima => _clima.simularFalla;

  Future<void> iniciar() async {
    refugios = await _refugios.obtenerRefugios();
    try {
      recorrido.addAll(await _posiciones.recorrido(idAndinista));
      if (recorrido.isNotEmpty) posicionAndinista = recorrido.last;
    } catch (_) {}
    notifyListeners();

    _subPos = _posiciones.escucharUltima(idAndinista).listen((p) {
      if (p == null) return;
      final anterior = posicionAndinista;
      if (anterior == null || p.creadoEn != anterior.creadoEn) {
        recorrido.add(p);
        if (recorrido.length > 60) recorrido.removeAt(0);
      }
      posicionAndinista = p;
      errorTiempoReal = null;
      notifyListeners();
    }, onError: _errorRealtime);

    _subEv = _eventos.escucharEventos().listen((lista) {
      eventos = lista;
      final pendientes =
          lista.where((e) => e.esAlerta && !e.atendido).toList();
      alertaActiva = pendientes.isEmpty ? null : pendientes.first;
      for (final e in pendientes) {
        if (_alertasVistas.add(e.id)) contadorAlertasNuevas++;
      }
      notifyListeners();
    }, onError: _errorRealtime);
  }

  void _errorRealtime(Object e) {
    errorTiempoReal = 'Tiempo real no disponible: $e';
    _logs.registrar('realtime', errorTiempoReal!,
        nivel: NivelLog.error, usuarioId: usuario.id);
    notifyListeners();
  }

  void alternarSeguir() {
    seguir = !seguir;
    notifyListeners();
  }

  Future<void> atenderAlerta() async {
    final a = alertaActiva;
    if (a == null) return;
    alertaActiva = null;
    notifyListeners();
    try {
      await _eventos.marcarAtendido(a.id);
      _logs.registrar('rescate', 'Alerta de caída marcada como atendida',
          usuarioId: usuario.id);
    } catch (_) {}
  }

  set simularFallaClima(bool v) {
    _clima.simularFalla = v;
    _logs.registrar('clima', 'Simulación de falla de API: ${v ? 'ON' : 'OFF'}',
        usuarioId: usuario.id);
    notifyListeners();
  }

  Future<void> consultarClima() async {
    final p = posicionAndinista;
    if (p == null) {
      estadoClima = EstadoClima.error;
      errorClima = 'Aún no hay una posición del andinista para consultar.';
      notifyListeners();
      return;
    }
    estadoClima = EstadoClima.cargando;
    errorClima = null;
    notifyListeners();
    try {
      clima = await _clima.consultar(p.latitud, p.longitud);
      estadoClima = EstadoClima.listo;
      _logs.registrar('clima',
          'Clima en ${p.texto}: ${clima!.temperatura} °C, viento ${clima!.viento} km/h',
          usuarioId: usuario.id);
    } on FallaDominio catch (e) {
      estadoClima = EstadoClima.error;
      errorClima = e.mensaje;
      _logs.registrar('clima', 'Falla de la API del clima: ${e.mensaje}',
          nivel: NivelLog.error, usuarioId: usuario.id);
    }
    notifyListeners();
  }

  void detener() {
    _subPos?.cancel();
    _subEv?.cancel();
    _subPos = null;
    _subEv = null;
  }

  @override
  void dispose() {
    detener();
    super.dispose();
  }
}
