import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../widgets/comunes.dart';

/// Se muestra si el APK se compiló sin SUPABASE_URL / SUPABASE_ANON_KEY.
class ConfigFaltanteScreen extends StatelessWidget {
  const ConfigFaltanteScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.degradadoCielo),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ChipStarlink(claro: true),
                  const Spacer(),
                  const Icon(Icons.cloud_off_rounded,
                      color: Colors.white, size: 56),
                  const SizedBox(height: 16),
                  Text('Falta configurar Supabase',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: Colors.white)),
                  const SizedBox(height: 12),
                  const Text(
                    'Compila la app con tus llaves:\n\n'
                    'flutter build apk --release --dart-define-from-file=env.json\n\n'
                    'Usa env.example.json como plantilla.',
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                  const Spacer(),
                  const FondoMontanas(altura: 140),
                ],
              ),
            ),
          ),
        ),
      );
}
