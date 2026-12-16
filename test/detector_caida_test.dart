import 'package:cnt_routes/domain/entities/otros.dart';
import 'package:cnt_routes/domain/usecases/detector_caida.dart';
import 'package:flutter_test/flutter_test.dart';

LecturaAcelerometro _l(double g, int ms) => LecturaAcelerometro(
      x: 0,
      y: 0,
      z: g * 9.80665,
      esReal: true,
      instante: DateTime(2026, 12, 16).add(Duration(milliseconds: ms)),
    );

void main() {
  group('DetectorCaida', () {
    test('teléfono quieto (1 g) no es caída', () {
      final d = DetectorCaida();
      for (var i = 0; i < 100; i++) {
        expect(d.procesar(_l(1.0, i * 20)), isFalse);
      }
    });

    test('caída libre seguida de impacto es posible caída', () {
      final d = DetectorCaida();
      expect(d.procesar(_l(1.0, 0)), isFalse);
      expect(d.procesar(_l(0.2, 20)), isFalse); // caída libre
      expect(d.procesar(_l(0.1, 200)), isFalse);
      expect(d.procesar(_l(3.4, 400)), isTrue); // impacto
    });

    test('impacto sin caída libre previa (golpe) no es caída', () {
      final d = DetectorCaida();
      expect(d.procesar(_l(1.0, 0)), isFalse);
      expect(d.procesar(_l(3.5, 20)), isFalse);
    });

    test('impacto fuera de la ventana de tiempo no cuenta', () {
      final d = DetectorCaida();
      expect(d.procesar(_l(0.2, 0)), isFalse);
      expect(d.procesar(_l(1.0, 2000)), isFalse);
      expect(d.procesar(_l(3.5, 2100)), isFalse);
    });

    test('enfriamiento evita detecciones repetidas', () {
      final d = DetectorCaida();
      d.procesar(_l(0.2, 0));
      expect(d.procesar(_l(3.0, 100)), isTrue);
      d.procesar(_l(0.2, 300));
      expect(d.procesar(_l(3.0, 400)), isFalse);
    });
  });
}
