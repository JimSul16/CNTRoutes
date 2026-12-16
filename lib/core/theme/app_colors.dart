import 'package:flutter/material.dart';

/// Paleta alpina de CNT Routes: glaciar, nieve, roca y naranja de rescate.
class AppColors {
  AppColors._();

  static const Color glaciar = Color(0xFF0B6E99); // primario
  static const Color glaciarClaro = Color(0xFF4FB3D9);
  static const Color cumbre = Color(0xFF0E1A24); // fondo oscuro
  static const Color nieve = Color(0xFFF3F7FA); // fondo claro
  static const Color roca = Color(0xFF5B6B79);
  static const Color rescate = Color(0xFFFF6B2C); // rescatista / acentos
  static const Color peligro = Color(0xFFD7263D); // alertas de caída
  static const Color musgo = Color(0xFF2E9E6A); // estados OK
  static const Color starlink = Color(0xFF7C5CFF); // indicador satelital

  static const LinearGradient degradadoAndinista = LinearGradient(
    colors: [Color(0xFF0B6E99), Color(0xFF16324F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient degradadoRescatista = LinearGradient(
    colors: [Color(0xFFFF6B2C), Color(0xFFB8361E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient degradadoCielo = LinearGradient(
    colors: [Color(0xFF16324F), Color(0xFF0B6E99), Color(0xFF4FB3D9)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
