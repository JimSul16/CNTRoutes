import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../viewmodels/andinista_viewmodel.dart';

/// Pantalla completa con la cuenta regresiva de 20 s y el botón "Estoy bien".
class CuentaRegresivaOverlay extends StatefulWidget {
  const CuentaRegresivaOverlay({super.key});

  @override
  State<CuentaRegresivaOverlay> createState() => _CuentaRegresivaOverlayState();
}

class _CuentaRegresivaOverlayState extends State<CuentaRegresivaOverlay> {
  int? _ultimo;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AndinistaViewModel>();
    final s = vm.segundosRestantes ?? 0;
    if (_ultimo != s) {
      _ultimo = s;
      s <= 5 ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
    }
    const total = Env.segundosCuentaRegresiva;
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF5A0B16), AppColors.peligro, Color(0xFFFF6B2C)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const SizedBox(height: 12),
              const Icon(Icons.warning_amber_rounded,
                      color: Colors.white, size: 54)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(
                      begin: const Offset(0.9, 0.9),
                      end: const Offset(1.1, 1.1),
                      duration: 500.ms),
              const SizedBox(height: 12),
              Text(
                vm.caidaSimulada
                    ? 'Caída simulada'
                    : 'Posible caída detectada',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 6),
              const Text(
                'Si no respondes, se avisará al rescatista con tu posición.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const Spacer(),
              SizedBox(
                width: 220,
                height: 220,
                child: Stack(alignment: Alignment.center, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: s / total),
                    duration: const Duration(milliseconds: 900),
                    builder: (_, v, _) => SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: v,
                        strokeWidth: 12,
                        strokeCap: StrokeCap.round,
                        color: Colors.white,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: Text('$s',
                        key: ValueKey(s),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 84,
                            fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 72,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.musgo,
                    textStyle: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    context.read<AndinistaViewModel>().estoyBien();
                  },
                  icon: const Icon(Icons.check_circle_rounded, size: 30),
                  label: const Text('ESTOY BIEN'),
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.03, duration: 700.ms),
              const SizedBox(height: 12),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 250.ms);
  }
}
