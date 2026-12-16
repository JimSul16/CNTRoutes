import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/otros.dart';
import '../../../domain/entities/posicion.dart';
import '../../viewmodels/rescatista_viewmodel.dart';
import '../../widgets/comunes.dart';

/// Interpola LatLng para que el marcador se deslice entre posiciones.
class _LatLngTween extends Tween<LatLng> {
  _LatLngTween({super.end});
  @override
  LatLng lerp(double t) => LatLng(
        begin!.latitude + (end!.latitude - begin!.latitude) * t,
        begin!.longitude + (end!.longitude - begin!.longitude) * t,
      );
}

class RescatistaMapa extends StatefulWidget {
  const RescatistaMapa({super.key});

  @override
  State<RescatistaMapa> createState() => _RescatistaMapaState();
}

class _RescatistaMapaState extends State<RescatistaMapa> {
  final _mapa = MapController();
  bool _listo = false;
  bool _topo = false;
  Posicion? _ultimaSeguida;
  static const _chimborazo = LatLng(-1.4693, -78.8175);

  LatLng _ll(Posicion p) => LatLng(p.latitud, p.longitud);

  void _seguirSiCorresponde(RescatistaViewModel vm) {
    final p = vm.posicionAndinista;
    if (!_listo || !vm.seguir || p == null || identical(p, _ultimaSeguida)) {
      return;
    }
    _ultimaSeguida = p;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _mapa.move(_ll(p), _mapa.camera.zoom < 12 ? 14 : _mapa.camera.zoom);
    });
  }

  void _verRefugio(Refugio r) {
    _mapa.move(LatLng(r.latitud, r.longitud), 14);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${r.nombre} · ${r.montana} · ${r.altitud} m'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RescatistaViewModel>();
    _seguirSiCorresponde(vm);
    final p = vm.posicionAndinista;
    final esquema = Theme.of(context).colorScheme;

    return Stack(children: [
      FlutterMap(
        mapController: _mapa,
        options: MapOptions(
          initialCenter: p == null ? _chimborazo : _ll(p),
          initialZoom: 12,
          onMapReady: () => setState(() => _listo = true),
          onPositionChanged: (_, gesto) {
            if (gesto && vm.seguir) vm.alternarSeguir();
          },
        ),
        children: [
          TileLayer(
            urlTemplate: _topo
                ? 'https://tile.opentopomap.org/{z}/{x}/{y}.png'
                : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: Env.paqueteApp,
            maxZoom: _topo ? 17 : 19,
          ),
          if (vm.recorrido.length > 1)
            PolylineLayer(polylines: [
              Polyline(
                points: vm.recorrido.map(_ll).toList(),
                strokeWidth: 4,
                color: AppColors.glaciar.withValues(alpha: 0.7),
                pattern: StrokePattern.dashed(segments: const [10, 6]),
              ),
            ]),
          MarkerLayer(markers: [
            for (final r in vm.refugios)
              Marker(
                point: LatLng(r.latitud, r.longitud),
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: () => _verRefugio(r),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.rescate,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(Icons.cabin_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ),
          ]),
          if (p != null)
            TweenAnimationBuilder<LatLng>(
              tween: _LatLngTween(end: _ll(p)),
              duration: const Duration(milliseconds: 1400),
              curve: Curves.easeInOutCubic,
              builder: (_, pos, _) => MarkerLayer(markers: [
                Marker(
                  point: pos,
                  width: 90,
                  height: 90,
                  child: const _MarcadorAndinista(),
                ),
              ]),
            ),
        ],
      ),
      // Atribución obligatoria de OpenStreetMap
      Positioned(
        right: 8,
        bottom: 4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          color: Colors.white70,
          child: Text(
              _topo ? '© OpenStreetMap · OpenTopoMap' : '© OpenStreetMap contributors',
              style: const TextStyle(fontSize: 10, color: Colors.black87)),
        ),
      ),
      Positioned(
        right: 12,
        top: 12,
        child: Column(children: [
          FloatingActionButton.small(
            heroTag: 'seguir',
            tooltip: 'Seguir al andinista',
            backgroundColor: vm.seguir ? esquema.primary : esquema.surface,
            foregroundColor: vm.seguir ? esquema.onPrimary : esquema.primary,
            onPressed: vm.alternarSeguir,
            child: const Icon(Icons.gps_fixed_rounded),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'capa',
            tooltip: 'Cambiar mapa',
            onPressed: () => setState(() => _topo = !_topo),
            child: Icon(_topo ? Icons.map_rounded : Icons.terrain_rounded),
          ),
        ]),
      ),
      if (vm.errorTiempoReal != null)
        Positioned(
          left: 12,
          right: 70,
          top: 12,
          child: Card(
            color: AppColors.peligro,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(vm.errorTiempoReal!,
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ),
          ),
        ),
      Positioned(
        left: 12,
        right: 12,
        bottom: 22,
        child: _PanelAndinista(vm: vm),
      ),
    ]);
  }
}

class _MarcadorAndinista extends StatelessWidget {
  const _MarcadorAndinista();

  @override
  Widget build(BuildContext context) => Stack(alignment: Alignment.center, children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.glaciar.withValues(alpha: 0.25),
            shape: BoxShape.circle,
          ),
        )
            .animate(onPlay: (c) => c.repeat())
            .scaleXY(begin: 0.3, end: 1, duration: 1600.ms)
            .fadeOut(duration: 1600.ms),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: AppColors.degradadoAndinista,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))
            ],
          ),
          child: const Icon(Icons.hiking_rounded, color: Colors.white, size: 22),
        ),
      ]);
}

class _PanelAndinista extends StatelessWidget {
  const _PanelAndinista({required this.vm});
  final RescatistaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final p = vm.posicionAndinista;
    return Card(
      elevation: 6,
      shadowColor: Colors.black38,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppColors.degradadoAndinista,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.hiking_rounded, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Andinista',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(
                  p == null
                      ? 'Esperando la primera posición…'
                      : '${p.texto} · ${haceCuanto(p.creadoEn)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ]),
            ),
            FilledButton.tonalIcon(
              onPressed: vm.estadoClima == EstadoClima.cargando
                  ? null
                  : vm.consultarClima,
              icon: const Icon(Icons.thermostat_rounded),
              label: const Text('Clima'),
            ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: _ContenidoClima(vm: vm),
          ),
        ]),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.3);
  }
}

class _ContenidoClima extends StatelessWidget {
  const _ContenidoClima({required this.vm});
  final RescatistaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final interruptor = Row(children: [
      const Icon(Icons.bug_report_rounded, size: 16, color: AppColors.roca),
      const SizedBox(width: 6),
      const Expanded(
          child: Text('Modo prueba: forzar falla de la API',
              style: TextStyle(fontSize: 12))),
      Switch(
        value: vm.simularFallaClima,
        onChanged: (v) => vm.simularFallaClima = v,
      ),
    ]);

    switch (vm.estadoClima) {
      case EstadoClima.inicial:
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: interruptor,
        );
      case EstadoClima.cargando:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: LinearProgressIndicator(),
        );
      case EstadoClima.error:
        return Column(children: [
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.peligro.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              const Icon(Icons.cloud_off_rounded, color: AppColors.peligro),
              const SizedBox(width: 10),
              Expanded(
                child: Text('No se pudo consultar el clima.\n${vm.errorClima}',
                    style: const TextStyle(color: AppColors.peligro)),
              ),
              TextButton(
                  onPressed: vm.consultarClima, child: const Text('Reintentar')),
            ]),
          ).animate().shakeX(hz: 4, amount: 4),
          interruptor,
        ]);
      case EstadoClima.listo:
        final c = vm.clima!;
        return Column(children: [
          const SizedBox(height: 12),
          Row(children: [
            _Metrica(
                icono: Icons.thermostat_rounded,
                valor: '${c.temperatura.toStringAsFixed(1)} °C',
                etiqueta: 'Sensación ${c.sensacion.toStringAsFixed(1)} °C',
                color: AppColors.rescate),
            const SizedBox(width: 10),
            _Metrica(
                icono: Icons.air_rounded,
                valor: '${c.viento.toStringAsFixed(0)} km/h',
                etiqueta:
                    '${c.puntoCardinal} · ráfagas ${c.rafagas.toStringAsFixed(0)}',
                color: AppColors.glaciar),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Text(c.descripcion, style: Theme.of(context).textTheme.bodySmall),
            const Spacer(),
            Text('Open-Meteo', style: Theme.of(context).textTheme.bodySmall),
          ]),
          interruptor,
        ]).animate().fadeIn(duration: 300.ms);
    }
  }
}

class _Metrica extends StatelessWidget {
  const _Metrica({
    required this.icono,
    required this.valor,
    required this.etiqueta,
    required this.color,
  });

  final IconData icono;
  final String valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            Icon(icono, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(valor,
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800, color: color)),
                Text(etiqueta,
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      );
}
