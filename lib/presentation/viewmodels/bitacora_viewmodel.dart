import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/evento.dart';
import '../../domain/entities/otros.dart';
import '../../domain/repositories/repositorios.dart';

/// Historial de eventos destacados y mensajes del sistema (logs).
class BitacoraViewModel extends ChangeNotifier {
  BitacoraViewModel({
    required EventoRepository eventos,
    required LogRepository logs,
  }) {
    _subEv = eventos.escucharEventos().listen((e) {
      this.eventos = e;
      notifyListeners();
    }, onError: (Object e) {
      error = 'Error al leer eventos: $e';
      notifyListeners();
    });
    _subLog = logs.escucharLogs().listen((l) {
      this.logs = l;
      notifyListeners();
    }, onError: (Object e) {
      error = 'Error al leer logs: $e';
      notifyListeners();
    });
  }

  StreamSubscription<List<Evento>>? _subEv;
  StreamSubscription<List<LogSistema>>? _subLog;
  List<Evento> eventos = const [];
  List<LogSistema> logs = const [];
  String? error;

  @override
  void dispose() {
    _subEv?.cancel();
    _subLog?.cancel();
    super.dispose();
  }
}
