import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/di/dependencias.dart';
import '../../../domain/entities/usuario.dart';
import '../../viewmodels/andinista_viewmodel.dart';
import '../../viewmodels/bitacora_viewmodel.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../viewmodels/sesion_viewmodel.dart';
import '../../widgets/comunes.dart';
import '../comun/bitacora_screen.dart';
import '../comun/chat_screen.dart';
import '../login_screen.dart';
import 'andinista_panel.dart';
import 'cuenta_regresiva_overlay.dart';

class AndinistaHome extends StatelessWidget {
  const AndinistaHome({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.read<Dependencias>();
    final u = context.read<SesionViewModel>().usuario!;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AndinistaViewModel(
            usuario: u,
            sensor: d.sensor,
            ubicacion: d.ubicacion,
            posiciones: d.posiciones,
            eventos: d.eventos,
            logs: d.logs,
            protocolo: d.protocoloCaida,
          )..iniciar(),
        ),
        ChangeNotifierProvider(
            create: (_) => ChatViewModel(usuario: u, chat: d.chat, logs: d.logs)),
        ChangeNotifierProvider(
            create: (_) => BitacoraViewModel(eventos: d.eventos, logs: d.logs)),
      ],
      child: _Shell(usuario: u),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell({required this.usuario});
  final Usuario usuario;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AndinistaViewModel>().revisarPermiso();
    }
  }

  Future<void> _salir() async {
    if (!await confirmarSalida(context, Rol.andinista)) return;
    if (!mounted) return;
    context.read<AndinistaViewModel>().detener();
    final sesion = context.read<SesionViewModel>();
    final nav = Navigator.of(context);
    await sesion.cerrarSesion();
    nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final enCuenta =
        context.select<AndinistaViewModel, bool>((vm) => vm.cuentaEnCurso);
    final paginas = [
      const AndinistaPanel(),
      const ChatScreen(),
      const BitacoraScreen(),
    ];
    return Stack(children: [
      Scaffold(
        appBar: AppBar(
          title: Row(children: [
            const Text('Ascenso'),
            const SizedBox(width: 10),
            const InsigniaRol(rol: Rol.andinista),
          ]),
          actions: [
            IconButton(
              tooltip: 'Salir',
              icon: const Icon(Icons.logout_rounded),
              onPressed: _salir,
            ),
          ],
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOut,
          child: KeyedSubtree(key: ValueKey(_tab), child: paginas[_tab]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.terrain_outlined),
                selectedIcon: Icon(Icons.terrain_rounded),
                label: 'Ascenso'),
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
      ),
      if (enCuenta) const CuentaRegresivaOverlay(),
    ]);
  }
}
