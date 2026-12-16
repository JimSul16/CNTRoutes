# CNT Routes 🏔️🛰️

Aplicación Flutter para un **escenario ficticio**: CNT ofrece planes móviles con datos satelitales Starlink en los refugios de alta montaña.
Dos roles:

- **Andinista**: sube la montaña, comparte su posición cada 15 s y su teléfono detecta caídas con el **acelerómetro**.
- **Rescatista**: guarda el refugio, ve al andinista en el mapa, consulta el clima y conversa con él por chat en tiempo real.

| | |
|---|---|
| Base de datos y tiempo real | Supabase (Postgres + Realtime). **No usa Supabase Auth** |
| Mapa | `flutter_map` + OpenStreetMap / OpenTopoMap (sin costo) |
| Clima | [Open-Meteo](https://open-meteo.com) (tier gratuito, sin llave) |
| Sensor | `sensors_plus` (acelerómetro) · `geolocator` (GPS) |
| Estado | `provider` (MVVM) |

## Capturas

Tomadas en un TECNO LH7n con Android 14. Las 17 capturas están en [`docs/evidencias`](docs/evidencias) y cada escenario se detalla en [VERIFICACION_FUNCIONALIDAD.md](VERIFICACION_FUNCIONALIDAD.md).

| Inicio de sesión | Andinista | Rescatista |
|:---:|:---:|:---:|
| <img src="docs/evidencias/01-pantalla-login.png" width="220"> | <img src="docs/evidencias/07-seguimiento-gps.png" width="220"> | <img src="docs/evidencias/09-clima.png" width="220"> |

**Detección de caídas**

| Cuenta regresiva (20 s) | “Estoy bien” | Sin respuesta |
|:---:|:---:|:---:|
| <img src="docs/evidencias/04-cuenta-regresiva.png" width="220"> | <img src="docs/evidencias/05-estoy-bien.png" width="220"> | <img src="docs/evidencias/06-sin-respuesta-andinista.png" width="220"> |

| Aviso al rescatista | Alerta en el chat | Sensor en vivo (REAL) |
|:---:|:---:|:---:|
| <img src="docs/evidencias/06-aviso-rescatista.png" width="220"> | <img src="docs/evidencias/06-alerta-chat.png" width="220"> | <img src="docs/evidencias/03-sensor-real.png" width="220"> |

**Permisos, clima y bitácora**

| Permiso denegado | Clima | Falla de la API |
|:---:|:---:|:---:|
| <img src="docs/evidencias/08-permiso-denegado-botones.png" width="220"> | <img src="docs/evidencias/09-clima.png" width="220"> | <img src="docs/evidencias/10-error-clima.png" width="220"> |

| Bitácora: eventos | Bitácora: sistema | Cerrar sesión |
|:---:|:---:|:---:|
| <img src="docs/evidencias/12-bitacora-eventos.png" width="220"> | <img src="docs/evidencias/12-bitacora-sistema.png" width="220"> | <img src="docs/evidencias/02-dialogo-salir.png" width="220"> |

## Arquitectura

```
lib/
├─ core/          config (Env), tema/colores, inyección de dependencias
├─ domain/        entidades · contratos de repositorios · casos de uso
│                 (DetectorCaida, ProtocoloCaida)
├─ data/          datasources (acelerómetro, GPS, Open-Meteo)
│                 repositorios (Supabase, clima, sensor, ubicación)
└─ presentation/  viewmodels (ChangeNotifier) · pantallas · widgets
```

La **interfaz nunca accede directamente** al sensor, a Supabase ni a la API externa. Las pantallas solo hablan con *ViewModels*. Estos usan los contratos de `domain/`, y las implementaciones de `data/` se conectan en `core/di/dependencias.dart`.

## Configuración

1. Crea un proyecto en [supabase.com](https://supabase.com).
2. En **SQL Editor**, ejecuta [`supabase/schema.sql`](supabase/schema.sql). El script crea las tablas, los usuarios, los refugios, las políticas y la configuración de Realtime.
3. Copia `env.example.json` como `env.json` y completa estos datos de *Project Settings → API*:
   ```json
   { "SUPABASE_URL": "https://xxxx.supabase.co", "SUPABASE_ANON_KEY": "..." }
   ```
   `env.json` está en `.gitignore`, así que no se sube al repositorio.

Usuarios de demostración:

| Usuario | PIN |
|---|---|
| andinista | 1234 |
| rescatista | 4321 |

## Ejecutar y compilar (terminal)

```powershell
flutter pub get
flutter test
flutter run --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.

En Windows, si el nombre de usuario tiene espacios (por ejemplo `C:\Users\APP MOVILES`), Gradle falla con *"Unable to establish loopback connection"*. En ese caso compila con el script, que usa una carpeta temporal sin espacios:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build_apk.ps1
```

Requisitos: Android SDK 36 y NDK `28.2.13676358`. Para instalar el NDK: `sdkmanager --install "ndk;28.2.13676358"`.

## Funcionalidades

- Login por rol con PIN, validado con la función RPC `iniciar_sesion` (el PIN nunca se expone).
- Botón **Salir**: detiene el sensor y el envío de posiciones, y guarda el evento de salida.
- Lectura del acelerómetro en vivo, con etiqueta **REAL / FICTICIO**.
- Detección de caída (caída libre seguida de impacto) y botón **Simular caída**.
- Cuenta regresiva de 20 s con **Estoy bien**. Si nadie responde, se guarda el evento con la posición, se muestra un aviso al rescatista y aparece una alerta en el chat.
- Posición guardada cada 15 s. En el mapa del rescatista el marcador se desliza sin recargar.
- Si se deniega el permiso de ubicación, aparece un mensaje que explica por qué se necesita.
- Clima (temperatura y viento) en la posición del andinista, con manejo de errores y un interruptor para forzar la falla de la API.
- Chat en tiempo real con historial.
- Bitácora con los eventos destacados y los mensajes del sistema (logs).

Criterios de aceptación: [`docs/aceptacion.feature`](docs/aceptacion.feature) · Verificación: [`VERIFICACION_FUNCIONALIDAD.md`](VERIFICACION_FUNCIONALIDAD.md)

> Proyecto académico. Las políticas de Supabase están abiertas para el rol `anon` y no son aptas para producción. Las coordenadas de los refugios son aproximadas.
