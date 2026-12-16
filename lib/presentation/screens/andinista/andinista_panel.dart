import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/repositories/repositorios.dart';
import '../../viewmodels/andinista_viewmodel.dart';
import '../../widgets/comunes.dart';

class AndinistaPanel extends StatelessWidget {
  const AndinistaPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AndinistaViewModel>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _Encabezado(vm: vm),
        const SizedBox(height: 14),
        if (vm.resultado != ResultadoCaida.ninguno) ...[
          _BannerResultado(vm: vm),
          const SizedBox(height: 14),
        ],
        _TarjetaSensor(vm: vm),
        const SizedBox(height: 14),
        vm.estadoPermiso == null || vm.estadoPermiso == EstadoPermiso.concedido
            ? _TarjetaUbicacion(vm: vm)
            : _TarjetaPermisoDenegado(vm: vm),
        const SizedBox(height: 14),
        _TarjetaCaida(vm: vm),
      ],
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.vm});
  final AndinistaViewModel vm;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: AppColors.degradadoAndinista,
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          const Positioned(
              left: 0, right: 0, bottom: 0, child: FondoMontanas(altura: 90)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const ChipStarlink(claro: true),
              const SizedBox(height: 12),
              Text('Hola, ${vm.usuario.nombre}',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text(
                vm.rastreando
                    ? 'Compartiendo tu posición cada ${vm.segundosIntervalo} s'
                    : 'Posición sin compartir',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 26),
            ]),
          ),
        ]),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1);
}

class _TarjetaSensor extends StatelessWidget {
  const _TarjetaSensor({required this.vm});
  final AndinistaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final l = vm.lectura;
    final real = l?.esReal ?? false;
    final colorModo = real ? AppColors.musgo : AppColors.starlink;
    final colorG = (l?.enG ?? 1) > 2
        ? AppColors.peligro
        : (l?.enG ?? 1) < 0.5
            ? AppColors.rescate
            : Theme.of(context).colorScheme.primary;
    return TarjetaSeccion(
      titulo: 'Acelerómetro',
      icono: Icons.vibration_rounded,
      indice: 1,
      accion: l == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colorModo.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(real ? 'REAL' : 'FICTICIO',
                  style: TextStyle(
                      color: colorModo,
                      fontWeight: FontWeight.w800,
                      fontSize: 12)),
            ),
      child: l == null
          ? const LinearProgressIndicator()
          : Column(children: [
              Row(children: [
                _Eje('X', l.x),
                _Eje('Y', l.y),
                _Eje('Z', l.z),
                Expanded(
                  child: Column(children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: colorG),
                      child: Text(l.enG.toStringAsFixed(2)),
                    ),
                    const Text('g total', style: TextStyle(fontSize: 12)),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Sparkline(valores: vm.historialG, color: colorG),
              const SizedBox(height: 6),
              Row(children: [
                Text(
                  real
                      ? 'Sensor físico del teléfono'
                      : 'Sin sensor: datos ficticios',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                Text('Pico ${vm.picoG.toStringAsFixed(2)} g',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
            ]),
    );
  }
}

class _Eje extends StatelessWidget {
  const _Eje(this.nombre, this.valor);
  final String nombre;
  final double valor;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(valor.toStringAsFixed(2),
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()])),
          Text('$nombre m/s²', style: const TextStyle(fontSize: 11)),
        ]),
      );
}

class _TarjetaUbicacion extends StatelessWidget {
  const _TarjetaUbicacion({required this.vm});
  final AndinistaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final p = vm.ultimaPosicion;
    return TarjetaSeccion(
      titulo: 'Seguimiento GPS',
      icono: Icons.my_location_rounded,
      color: AppColors.glaciar,
      indice: 2,
      accion: vm.rastreando
          ? const Icon(Icons.circle, size: 12, color: AppColors.musgo)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fade(begin: 0.2, end: 1, duration: 700.ms)
          : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Dato('Posición', p?.texto ?? 'Obteniendo…'),
        _Dato('Altitud',
            p?.altitud == null ? '—' : '${p!.altitud!.toStringAsFixed(0)} m'),
        _Dato('Último envío', haceCuanto(vm.ultimoEnvio)),
        _Dato('Posiciones enviadas', '${vm.posicionesEnviadas}'),
        if (vm.errorUbicacion != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(vm.errorUbicacion!,
                style: const TextStyle(color: AppColors.peligro)),
          ),
      ]),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor);
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(etiqueta, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Text(valor,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}

class _TarjetaPermisoDenegado extends StatelessWidget {
  const _TarjetaPermisoDenegado({required this.vm});
  final AndinistaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final apagado = vm.estadoPermiso == EstadoPermiso.servicioApagado;
    final permanente = vm.estadoPermiso == EstadoPermiso.denegadoPermanente;
    return TarjetaSeccion(
      titulo: apagado ? 'Ubicación desactivada' : 'Se necesita tu ubicación',
      icono: Icons.location_off_rounded,
      color: AppColors.peligro,
      indice: 2,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          apagado
              ? 'El GPS del teléfono está apagado. Actívalo para que el rescatista pueda seguirte.'
              : 'Se necesita el permiso de ubicación para compartir tu posición con el rescatista cada 15 segundos. Sin él no podrán encontrarte en una emergencia.',
        ),
        const SizedBox(height: 14),
        Row(children: [
          if (!apagado && !permanente)
            Expanded(
              child: FilledButton(
                onPressed: vm.solicitarPermiso,
                child: const Text('Conceder permiso'),
              ),
            ),
          if (!apagado && !permanente) const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: vm.abrirAjustes,
              child: Text(apagado ? 'Activar GPS' : 'Abrir ajustes'),
            ),
          ),
        ]),
      ]),
    ).animate().shakeX(hz: 3, amount: 3, duration: 500.ms);
  }
}

class _TarjetaCaida extends StatelessWidget {
  const _TarjetaCaida({required this.vm});
  final AndinistaViewModel vm;

  @override
  Widget build(BuildContext context) => TarjetaSeccion(
        titulo: 'Detección de caídas',
        icono: Icons.personal_injury_rounded,
        color: AppColors.peligro,
        indice: 3,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
              'Si el acelerómetro detecta caída libre seguida de un impacto, '
              'tendrás 20 s para responder "Estoy bien". Si no, se alerta al rescatista.'),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.peligro,
                  foregroundColor: Colors.white),
              onPressed: vm.cuentaEnCurso ? null : vm.simularCaida,
              icon: const Icon(Icons.flash_on_rounded),
              label: const Text('Simular caída'),
            ),
          ),
        ]),
      );
}

class _BannerResultado extends StatelessWidget {
  const _BannerResultado({required this.vm});
  final AndinistaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final bien = vm.resultado == ResultadoCaida.bien;
    final color = bien ? AppColors.musgo : AppColors.peligro;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(children: [
        Icon(bien ? Icons.verified_rounded : Icons.campaign_rounded,
            color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            bien
                ? 'Confirmaste que estás bien. No se avisó al rescatista.'
                : 'Sin respuesta: se guardó el evento con tu posición y se alertó al rescatista.',
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
            onPressed: vm.limpiarResultado,
            icon: const Icon(Icons.close_rounded)),
      ]),
    ).animate().fadeIn().slideY(begin: -0.3, curve: Curves.easeOutBack);
  }
}
