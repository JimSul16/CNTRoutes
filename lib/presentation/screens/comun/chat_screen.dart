import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/mensaje.dart';
import '../../../domain/entities/usuario.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../widgets/comunes.dart';

/// Chat en tiempo real (Supabase Realtime) compartido por ambos roles.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _texto = TextEditingController();
  final _scroll = ScrollController();
  int _cantidadPrevia = 0;

  @override
  void dispose() {
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final ok = await context.read<ChatViewModel>().enviar(_texto.text);
    if (ok) _texto.clear();
  }

  void _bajar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatViewModel>();
    if (vm.mensajes.length != _cantidadPrevia) {
      _cantidadPrevia = vm.mensajes.length;
      _bajar();
    }
    return Column(children: [
      if (vm.error != null)
        MaterialBanner(
          content: Text(vm.error!),
          leading: const Icon(Icons.wifi_off_rounded),
          actions: const [SizedBox.shrink()],
        ),
      Expanded(
        child: vm.cargando
            ? const Center(child: CircularProgressIndicator())
            : vm.mensajes.isEmpty
                ? const _Vacio()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    itemCount: vm.mensajes.length,
                    itemBuilder: (_, i) =>
                        _Burbuja(m: vm.mensajes[i], yo: vm.usuario),
                  ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _texto,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                onSubmitted: (_) => _enviar(),
                decoration: const InputDecoration(
                  hintText: 'Escribe un mensaje…',
                  prefixIcon: Icon(Icons.satellite_alt_rounded),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              iconSize: 26,
              padding: const EdgeInsets.all(14),
              onPressed: vm.enviando ? null : _enviar,
              icon: vm.enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.forum_rounded,
                  size: 64, color: Theme.of(context).colorScheme.primary)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: 0, end: -8, duration: 1200.ms),
          const SizedBox(height: 10),
          const Text('Aún no hay mensajes.\nSaluda por el enlace satelital.',
              textAlign: TextAlign.center),
        ]),
      );
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.m, required this.yo});
  final Mensaje m;
  final Usuario yo;

  @override
  Widget build(BuildContext context) {
    final hora = DateFormat('HH:mm').format(m.creadoEn);
    if (m.tipo == TipoMensaje.alerta) return _Alerta(m: m, hora: hora);
    if (m.tipo == TipoMensaje.sistema) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text('${m.contenido} · $hora',
              style: Theme.of(context).textTheme.bodySmall),
        ),
      );
    }

    final mio = m.usuarioId == yo.id;
    final rol = Rol.desdeId(m.rol);
    final color = rol == Rol.andinista ? AppColors.glaciar : AppColors.rescate;
    return Align(
      alignment: mio ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: mio ? color : Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mio ? 18 : 4),
              bottomRight: Radius.circular(mio ? 4 : 18),
            ),
            border: mio ? null : Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment:
                mio ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!mio)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(iconoRol(rol), size: 14, color: color),
                  const SizedBox(width: 4),
                  Text(rol.etiqueta,
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ]),
              Text(m.contenido,
                  style: TextStyle(color: mio ? Colors.white : null, fontSize: 15)),
              const SizedBox(height: 2),
              Text(hora,
                  style: TextStyle(
                      fontSize: 11,
                      color: mio ? Colors.white70 : Theme.of(context).hintColor)),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 250.ms)
        .slideX(begin: mio ? 0.15 : -0.15, curve: Curves.easeOut);
  }
}

class _Alerta extends StatelessWidget {
  const _Alerta({required this.m, required this.hora});
  final Mensaje m;
  final String hora;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.peligro, AppColors.rescate]),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          const Icon(Icons.sos_rounded, color: Colors.white, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('ALERTA DEL SISTEMA',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1)),
              Text(m.contenido,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              Text(hora,
                  style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
          ),
        ]),
      ).animate().fadeIn().shakeX(hz: 4, amount: 5, duration: 600.ms);
}
