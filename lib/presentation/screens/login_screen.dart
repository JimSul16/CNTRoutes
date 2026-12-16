import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/usuario.dart';
import '../viewmodels/sesion_viewmodel.dart';
import '../widgets/comunes.dart';
import 'andinista/andinista_home.dart';
import 'rescatista/rescatista_home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Rol _rol = Rol.andinista;
  final _pin = TextEditingController();
  bool _verPin = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    FocusScope.of(context).unfocus();
    final vm = context.read<SesionViewModel>();
    final ok = await vm.iniciarSesion(_rol, _pin.text);
    if (!ok || !mounted) return;
    final destino = _rol == Rol.andinista
        ? const AndinistaHome()
        : const RescatistaHome();
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, _, _) => destino,
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: Tween(begin: 0.96, end: 1.0)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
            child: child),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SesionViewModel>();
    final tema = Theme.of(context);
    return Scaffold(
      body: Stack(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          decoration: BoxDecoration(
            gradient: _rol == Rol.andinista
                ? AppColors.degradadoCielo
                : const LinearGradient(
                    colors: [Color(0xFF3A1610), Color(0xFFB8361E), Color(0xFFFF8A50)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
          ),
        ),
        const Positioned(
            left: 0, right: 0, bottom: 0, child: FondoMontanas(altura: 260)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ChipStarlink(claro: true)
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideX(begin: -0.2),
                  const SizedBox(height: 18),
                  Text('CNT Routes',
                          style: tema.textTheme.displaySmall?.copyWith(
                              color: Colors.white, fontWeight: FontWeight.w800))
                      .animate()
                      .fadeIn(delay: 100.ms, duration: 500.ms)
                      .slideY(begin: 0.3),
                  Text('Conectividad satelital para la alta montaña',
                          style: tema.textTheme.titleMedium
                              ?.copyWith(color: Colors.white70))
                      .animate()
                      .fadeIn(delay: 200.ms, duration: 500.ms),
                  const SizedBox(height: 28),
                  Text('¿Quién eres?',
                      style: tema.textTheme.titleMedium
                          ?.copyWith(color: Colors.white)),
                  const SizedBox(height: 12),
                  Row(children: [
                    for (final (i, r) in Rol.values.indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: _TarjetaRol(
                          rol: r,
                          seleccionado: _rol == r,
                          onTap: () => setState(() => _rol = r),
                        )
                            .animate()
                            .fadeIn(delay: (300 + 120 * i).ms)
                            .slideY(begin: 0.25, curve: Curves.easeOutBack),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _pin,
                    obscureText: !_verPin,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    onSubmitted: (_) => _entrar(),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'PIN de ${_rol.etiqueta.toLowerCase()}',
                      prefixIcon: const Icon(Icons.lock_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(_verPin
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded),
                        onPressed: () => setState(() => _verPin = !_verPin),
                      ),
                    ),
                  ).animate().fadeIn(delay: 520.ms),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    child: vm.error == null
                        ? const SizedBox(height: 12)
                        : Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(children: [
                              const Icon(Icons.error_rounded,
                                  color: Colors.white, size: 18),
                              const SizedBox(width: 6),
                              Expanded(
                                  child: Text(vm.error!,
                                      style: const TextStyle(color: Colors.white))),
                            ]),
                          ).animate().shakeX(hz: 5, amount: 4),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _rol == Rol.andinista
                            ? AppColors.glaciar
                            : AppColors.rescate,
                      ),
                      onPressed: vm.cargando ? null : _entrar,
                      icon: vm.cargando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(iconoRol(_rol)),
                      label: Text('Entrar como ${_rol.etiqueta}'),
                    ),
                  ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.3),
                  const SizedBox(height: 12),
                  const Text('Demo · andinista: 1234 · rescatista: 4321',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _TarjetaRol extends StatelessWidget {
  const _TarjetaRol({
    required this.rol,
    required this.seleccionado,
    required this.onTap,
  });

  final Rol rol;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final andinista = rol == Rol.andinista;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: seleccionado
              ? Colors.white
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: Colors.white.withValues(alpha: seleccionado ? 1 : 0.3),
              width: 1.5),
          boxShadow: seleccionado
              ? [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 18,
                      offset: const Offset(0, 8))
                ]
              : null,
        ),
        child: AnimatedScale(
          scale: seleccionado ? 1 : 0.96,
          duration: const Duration(milliseconds: 300),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: andinista
                    ? AppColors.degradadoAndinista
                    : AppColors.degradadoRescatista,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(iconoRol(rol), color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(rol.etiqueta,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: seleccionado ? AppColors.cumbre : Colors.white)),
            const SizedBox(height: 2),
            Text(andinista ? 'Sube y comparte su posición' : 'Guarda el refugio',
                style: TextStyle(
                    fontSize: 12,
                    color: seleccionado ? AppColors.roca : Colors.white70)),
          ]),
        ),
      ),
    );
  }
}
