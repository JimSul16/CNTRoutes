import '../entities/otros.dart';

/// Detecta una posible caída con el patrón clásico:
/// 1) caída libre (magnitud < [umbralCaidaLibreG]) seguida de
/// 2) un impacto (magnitud > [umbralImpactoG]) en menos de [ventana].
/// Lógica pura: no depende de Flutter ni del sensor, por eso es testeable.
class DetectorCaida {
  DetectorCaida({
    this.umbralCaidaLibreG = 0.45,
    this.umbralImpactoG = 2.5,
    this.ventana = const Duration(milliseconds: 1200),
    this.enfriamiento = const Duration(seconds: 5),
  });

  final double umbralCaidaLibreG;
  final double umbralImpactoG;
  final Duration ventana;
  final Duration enfriamiento;

  DateTime? _inicioCaidaLibre;
  DateTime? _ultimaDeteccion;

  /// Devuelve true en la lectura en que se confirma la posible caída.
  bool procesar(LecturaAcelerometro l) {
    final t = l.instante;
    if (_ultimaDeteccion != null &&
        t.difference(_ultimaDeteccion!) < enfriamiento) {
      return false;
    }
    final g = l.enG;
    if (g < umbralCaidaLibreG) {
      _inicioCaidaLibre ??= t;
      return false;
    }
    final inicio = _inicioCaidaLibre;
    if (inicio != null) {
      if (t.difference(inicio) > ventana) {
        _inicioCaidaLibre = null;
      } else if (g > umbralImpactoG) {
        _inicioCaidaLibre = null;
        _ultimaDeteccion = t;
        return true;
      }
    }
    return false;
  }

  void reiniciar() {
    _inicioCaidaLibre = null;
    _ultimaDeteccion = null;
  }
}
