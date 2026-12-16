import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/di/dependencias.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/usuario.dart';
import '../../viewmodels/bitacora_viewmodel.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../viewmodels/rescatista_viewmodel.dart';
import '../../viewmodels/sesion_viewmodel.dart';
import '../../widgets/comunes.dart';
import '../comun/bitacora_screen.dart';
import '../comun/chat_screen.dart';
import '../login_screen.dart';
import 'rescatista_mapa.dart';

class RescatistaHome extends StatelessWidget {
  const RescatistaHome({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.read<Dependencias>();
    final u = context.read<SesionViewModel>().usuario!;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => RescatistaViewModel(
            usuario: u,
            posiciones: d.posiciones,
            eventos: d.eventos,
            refugios: d.refugios,
            clima: d.clima,
            logs: d.logs,
          )..iniciar(),
        ),
        ChangeNotifierProvider(
            create: (_) => ChatViewModel(usuario: u, chat: d.chat, logs: d.logs)),
        ChangeNotifierProvider(
            create: (_) => BitacoraViewModel(eventos: d.eventos, logs: d.logs)),
      ],
      child: const _Shell(),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _tab = 0;
  int _alertasVistas = 0;

  Future<void> _salir() async {
    if (!await confirmarSalida(context, Rol.rescatista)) return;
    if (!mounted) return;
    context.read<RescatistaViewModel>().detener();
    final sesion = context.read<SesionViewModel>();
    final nav = Navigator.of(context);
    await sesion.cerrarSesion();
    nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RescatistaViewModel>();
    if (vm.contadorAlertasNuevas != _alertasVistas) {
      _alertasVistas = vm.contadorAlertasNuevas;
      HapticFeedback.vibrate();
    }
    const paginas = [RescatistaMapa(), ChatScreen(), BitacoraScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Text('Refugio'),
          SizedBox(width: 10),
          InsigniaRol(rol: Rol.rescatista),
        ]),
        actions: [
          IconButton(
            tooltip: 'Salir',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _salir,
          ),
        ],
      ),
      body: Column(children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          child: vm.alertaActiva == null
              ? const SizedBox(width: double.infinity)
              : _AvisoCaida(
                  vm: vm,
                  onVerMapa: () => setState(() => _tab = 0),
                ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(key: ValueKey(_tab), child: paginas[_tab]),
          ),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map_rounded),
              label: 'Mapa'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Chat'),
          NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'Bitácora'),
        ],
      ),
    );
  }
}

/// Aviso en pantalla cuando el andinista no respondió a una posible caída.
class _AvisoCaida extends StatelessWidget {
  const _AvisoCaida({required this.vm, required this.onVerMapa});
  final RescatistaViewModel vm;
  final VoidCallback onVerMapa;

  @override
  Widget build(BuildContext context) {
    final a = vm.alertaActiva!;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient:
            const LinearGradient(colors: [AppColors.peligro, AppColors.rescate]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: AppColors.peligro.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.sos_rounded, color: Colors.white, size: 30)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(begin: 0.85, end: 1.15, duration: 500.ms),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('¡Posible caída sin respuesta!',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(
          a.latitud == null
              ? 'El andinista no respondió. Posición desconocida.'
              : 'El andinista no respondió. Última posición: '
                  '${a.latitud!.toStringAsFixed(5)}, ${a.longitud!.toStringAsFixed(5)}',
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                  padding: const EdgeInsets.symmetric(vertical: 10)),
              onPressed: onVerMapa,
              icon: const Icon(Icons.map_rounded),
              label: const Text('Ver en mapa'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.peligro,
                  padding: const EdgeInsets.symmetric(vertical: 10)),
              onPressed: vm.atenderAlerta,
              icon: const Icon(Icons.done_all_rounded),
              label: const Text('Atendida'),
            ),
          ),
        ]),
      ]),
    )
        .animate(key: ValueKey(a.id))
        .fadeIn()
        .slideY(begin: -0.4, curve: Curves.easeOutBack)
        .then()
        .shakeX(hz: 5, amount: 6, duration: 600.ms);
  }
}
