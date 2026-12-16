import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/otros.dart';
import '../../viewmodels/bitacora_viewmodel.dart';

/// Historial: eventos destacados y mensajes del sistema (logs).
class BitacoraScreen extends StatefulWidget {
  const BitacoraScreen({super.key});

  @override
  State<BitacoraScreen> createState() => _BitacoraScreenState();
}

class _BitacoraScreenState extends State<BitacoraScreen> {
  int _vista = 0;
  final _fmt = DateFormat('dd/MM HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BitacoraViewModel>();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: SegmentedButton<int>(
          segments: [
            ButtonSegment(
                value: 0,
                icon: const Icon(Icons.flag_rounded),
                label: Text('Eventos (${vm.eventos.length})')),
            ButtonSegment(
                value: 1,
                icon: const Icon(Icons.terminal_rounded),
                label: Text('Sistema (${vm.logs.length})')),
          ],
          selected: {_vista},
          onSelectionChanged: (s) => setState(() => _vista = s.first),
        ),
      ),
      if (vm.error != null)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(vm.error!, style: const TextStyle(color: AppColors.peligro)),
        ),
      Expanded(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _vista == 0
              ? ListView.separated(
                  key: const ValueKey('ev'),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: vm.eventos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _FilaEvento(
                          e: vm.eventos[i], fmt: _fmt)
                      .animate()
                      .fadeIn(delay: (i.clamp(0, 10) * 40).ms)
                      .slideX(begin: 0.08),
                )
              : ListView.builder(
                  key: const ValueKey('log'),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: vm.logs.length,
                  itemBuilder: (_, i) => _FilaLog(l: vm.logs[i], fmt: _fmt),
                ),
        ),
      ),
    ]);
  }
}

class _FilaEvento extends StatelessWidget {
  const _FilaEvento({required this.e, required this.fmt});
  final Evento e;
  final DateFormat fmt;

  (IconData, Color) get _estilo => switch (e.tipo) {
        TipoEvento.ingreso => (Icons.login_rounded, AppColors.glaciar),
        TipoEvento.salida => (Icons.logout_rounded, AppColors.roca),
        TipoEvento.permisoConcedido => (Icons.location_on_rounded, AppColors.musgo),
        TipoEvento.permisoDenegado => (Icons.location_off_rounded, AppColors.rescate),
        TipoEvento.posibleCaida => (Icons.warning_amber_rounded, AppColors.rescate),
        TipoEvento.estoyBien => (Icons.verified_rounded, AppColors.musgo),
        TipoEvento.caidaSinRespuesta => (Icons.sos_rounded, AppColors.peligro),
      };

  @override
  Widget build(BuildContext context) {
    final (icono, color) = _estilo;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icono, color: color),
        ),
        title: Text(e.tipo.etiqueta,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text([
          '${e.usuarioId} · ${fmt.format(e.creadoEn)}',
          if (e.detalle != null) e.detalle!,
          if (e.latitud != null)
            '${e.latitud!.toStringAsFixed(5)}, ${e.longitud!.toStringAsFixed(5)}',
        ].join('\n')),
        isThreeLine: e.detalle != null || e.latitud != null,
        trailing: e.esAlerta
            ? Icon(e.atendido ? Icons.check_circle : Icons.priority_high_rounded,
                color: e.atendido ? AppColors.musgo : AppColors.peligro)
            : null,
      ),
    );
  }
}

class _FilaLog extends StatelessWidget {
  const _FilaLog({required this.l, required this.fmt});
  final LogSistema l;
  final DateFormat fmt;

  @override
  Widget build(BuildContext context) {
    final color = switch (l.nivel) {
      NivelLog.info => AppColors.glaciar,
      NivelLog.aviso => AppColors.rescate,
      NivelLog.error => AppColors.peligro,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6)),
          child: Text(l.nivel.name.toUpperCase(),
              style: TextStyle(
                  color: color, fontSize: 10, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(TextSpan(children: [
            TextSpan(
                text: '${fmt.format(l.creadoEn)} [${l.origen}] ',
                style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
            TextSpan(text: l.mensaje, style: const TextStyle(fontSize: 13)),
          ])),
        ),
      ]),
    );
  }
}
