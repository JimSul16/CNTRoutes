import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/usuario.dart';

/// Chip "CNT · Starlink" con antena que pulsa (enlace satelital activo).
class ChipStarlink extends StatelessWidget {
  const ChipStarlink({super.key, this.claro = false});
  final bool claro;

  @override
  Widget build(BuildContext context) {
    final color = claro ? Colors.white : AppColors.starlink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: claro ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.satellite_alt_rounded, size: 16, color: color)
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .rotate(begin: -0.04, end: 0.04, duration: 1400.ms),
        const SizedBox(width: 6),
        Text('CNT · Starlink',
            style: TextStyle(
                color: color, fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(width: 6),
        Container(width: 7, height: 7,
                decoration: const BoxDecoration(
                    color: AppColors.musgo, shape: BoxShape.circle))
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .fade(begin: 0.3, end: 1, duration: 800.ms),
      ]),
    );
  }
}

class InsigniaRol extends StatelessWidget {
  const InsigniaRol({super.key, required this.rol});
  final Rol rol;

  @override
  Widget build(BuildContext context) {
    final andinista = rol == Rol.andinista;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: andinista
            ? AppColors.degradadoAndinista
            : AppColors.degradadoRescatista,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(iconoRol(rol), size: 14, color: Colors.white),
        const SizedBox(width: 4),
        Text(rol.etiqueta,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

IconData iconoRol(Rol rol) =>
    rol == Rol.andinista ? Icons.hiking_rounded : Icons.health_and_safety_rounded;

/// Tarjeta con título e ícono; entra con fade + slide.
class TarjetaSeccion extends StatelessWidget {
  const TarjetaSeccion({
    super.key,
    required this.titulo,
    required this.icono,
    required this.child,
    this.color,
    this.accion,
    this.indice = 0,
  });

  final String titulo;
  final IconData icono;
  final Widget child;
  final Color? color;
  final Widget? accion;
  final int indice;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, color: c, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(titulo,
                    style: Theme.of(context).textTheme.titleMedium)),
            ?accion,
          ]),
          const SizedBox(height: 14),
          child,
        ]),
      ),
    )
        .animate()
        .fadeIn(duration: 380.ms, delay: (80 * indice).ms)
        .slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Fondo de montañas dibujado (cordillera estilizada en capas).
class FondoMontanas extends StatelessWidget {
  const FondoMontanas({super.key, this.altura = 220});
  final double altura;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: altura,
        width: double.infinity,
        child: CustomPaint(painter: _PintorMontanas()),
      );
}

class _PintorMontanas extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    void capa(List<Offset> picos, Color color) {
      final p = Path()..moveTo(0, s.height);
      for (final o in picos) {
        p.lineTo(o.dx * s.width, o.dy * s.height);
      }
      p
        ..lineTo(s.width, s.height)
        ..close();
      canvas.drawPath(p, Paint()..color = color);
    }

    capa(const [Offset(0, .55), Offset(.18, .3), Offset(.32, .5), Offset(.55, .12),
      Offset(.72, .42), Offset(.86, .28), Offset(1, .5)],
        Colors.white.withValues(alpha: 0.18));
    // nieve en la cumbre principal
    final nieve = Path()
      ..moveTo(.55 * s.width, .12 * s.height)
      ..lineTo(.49 * s.width, .24 * s.height)
      ..lineTo(.53 * s.width, .22 * s.height)
      ..lineTo(.56 * s.width, .26 * s.height)
      ..lineTo(.6 * s.width, .2 * s.height)
      ..close();
    canvas.drawPath(nieve, Paint()..color = Colors.white.withValues(alpha: 0.7));
    capa(const [Offset(0, .75), Offset(.22, .55), Offset(.4, .72), Offset(.62, .5),
      Offset(.8, .7), Offset(1, .6)],
        Colors.white.withValues(alpha: 0.12));
    capa(const [Offset(0, .9), Offset(.3, .78), Offset(.6, .9), Offset(.85, .8),
      Offset(1, .88)],
        Colors.white.withValues(alpha: 0.10));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gráfico de línea mínimo para la magnitud del acelerómetro (en g).
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.valores, required this.color});
  final List<double> valores;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 70,
        width: double.infinity,
        child: CustomPaint(painter: _PintorSparkline(valores, color)),
      );
}

class _PintorSparkline extends CustomPainter {
  _PintorSparkline(this.v, this.color);
  final List<double> v;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final guia = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..strokeWidth = 1;
    const maxG = 3.0;
    final y1g = s.height - (1 / maxG) * s.height;
    canvas.drawLine(Offset(0, y1g), Offset(s.width, y1g), guia);
    if (v.length < 2) return;
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = i / (v.length - 1) * s.width;
      final y = s.height - (math.min(v[i], maxG) / maxG) * s.height;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    final relleno = Path.from(path)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
        relleno,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & s));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _PintorSparkline old) => true;
}

String haceCuanto(DateTime? t) {
  if (t == null) return '—';
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 5) return 'justo ahora';
  if (d.inSeconds < 60) return 'hace ${d.inSeconds} s';
  if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
  return 'hace ${d.inHours} h';
}

Future<bool> confirmarSalida(BuildContext context, Rol rol) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.logout_rounded),
      title: const Text('¿Salir de la sesión?'),
      content: Text(rol == Rol.andinista
          ? 'Se detendrá el sensor y la app dejará de enviar tu posición al rescatista.'
          : 'Dejarás de ver la posición del andinista en tiempo real.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar')),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: const Text('Salir')),
      ],
    ),
  );
  return r ?? false;
}
