import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import '../../domain/entities/otros.dart';

/// Fuente del acelerómetro. Usa el sensor físico; si el dispositivo no lo
/// tiene (o no emite en 2 s) cambia a lecturas ficticias y las marca así.
class AcelerometroDataSource {
  Stream<LecturaAcelerometro> lecturas() {
    late final StreamController<LecturaAcelerometro> control;
    StreamSubscription<AccelerometerEvent>? real;
    Timer? simulado;
    Timer? vigilante;
    var recibioReal = false;

    void iniciarSimulado() {
      if (simulado != null || control.isClosed) return;
      real?.cancel();
      final rnd = math.Random();
      var t = 0.0;
      simulado = Timer.periodic(const Duration(milliseconds: 60), (_) {
        t += 0.06;
        double ruido() => (rnd.nextDouble() - 0.5) * 0.25;
        control.add(LecturaAcelerometro(
          x: 0.35 * math.sin(t * 1.3) + ruido(),
          y: 0.35 * math.cos(t * 0.9) + ruido(),
          z: 9.80665 + 0.2 * math.sin(t * 2.1) + ruido(),
          esReal: false,
          instante: DateTime.now(),
        ));
      });
    }

    control = StreamController<LecturaAcelerometro>(
      onListen: () {
        try {
          real = accelerometerEventStream(
                  samplingPeriod: SensorInterval.gameInterval)
              .listen(
            (e) {
              recibioReal = true;
              control.add(LecturaAcelerometro(
                x: e.x,
                y: e.y,
                z: e.z,
                esReal: true,
                instante: DateTime.now(),
              ));
            },
            onError: (_) => iniciarSimulado(),
            cancelOnError: true,
          );
        } catch (_) {
          iniciarSimulado();
        }
        vigilante = Timer(const Duration(seconds: 2), () {
          if (!recibioReal) iniciarSimulado();
        });
      },
      onCancel: () async {
        vigilante?.cancel();
        simulado?.cancel();
        await real?.cancel();
      },
    );
    return control.stream;
  }
}
