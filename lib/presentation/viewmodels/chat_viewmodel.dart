import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/mensaje.dart';
import '../../domain/entities/otros.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/repositorios.dart';

class ChatViewModel extends ChangeNotifier {
  ChatViewModel({
    required this.usuario,
    required ChatRepository chat,
    required LogRepository logs,
  })  : _chat = chat,
        _logs = logs {
    _sub = _chat.escucharMensajes().listen((m) {
      mensajes = m;
      cargando = false;
      error = null;
      notifyListeners();
    }, onError: (Object e) {
      cargando = false;
      error = 'No se pudo conectar al chat en tiempo real.';
      _logs.registrar('chat', '$error $e',
          nivel: NivelLog.error, usuarioId: usuario.id);
      notifyListeners();
    });
  }

  final Usuario usuario;
  final ChatRepository _chat;
  final LogRepository _logs;
  StreamSubscription<List<Mensaje>>? _sub;

  List<Mensaje> mensajes = const [];
  bool cargando = true;
  bool enviando = false;
  String? error;

  Future<bool> enviar(String texto) async {
    final t = texto.trim();
    if (t.isEmpty || enviando) return false;
    enviando = true;
    notifyListeners();
    try {
      await _chat.enviar(autor: usuario, contenido: t);
      return true;
    } on FallaDominio catch (e) {
      error = e.mensaje;
      _logs.registrar('chat', e.mensaje,
          nivel: NivelLog.error, usuarioId: usuario.id);
      return false;
    } finally {
      enviando = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
