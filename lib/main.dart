import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env.dart';
import 'core/di/dependencias.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/config_faltante_screen.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/viewmodels/sesion_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');

  if (!Env.configurado) {
    runApp(const _App(home: ConfigFaltanteScreen()));
    return;
  }

  await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey);
  final deps = Dependencias.produccion(Supabase.instance.client);
  deps.logs.registrar('app', 'Aplicación iniciada');

  runApp(MultiProvider(
    providers: [
      Provider<Dependencias>.value(value: deps),
      ChangeNotifierProvider(
        create: (_) => SesionViewModel(
          sesion: deps.sesion,
          eventos: deps.eventos,
          logs: deps.logs,
        ),
      ),
    ],
    child: const _App(home: LoginScreen()),
  ));
}

class _App extends StatelessWidget {
  const _App({required this.home});
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CNT Routes',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.claro(),
        darkTheme: AppTheme.oscuro(),
        themeMode: ThemeMode.system,
        home: home,
      );
}
