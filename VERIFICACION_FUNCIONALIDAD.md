# Verificación de funcionalidad · CNT Routes

Cada escenario está escrito en **Gherkin** y es un **criterio de aceptación**. El archivo completo está en [`docs/aceptacion.feature`](docs/aceptacion.feature).
Las capturas de evidencia se guardan en [`docs/evidencias/`](docs/evidencias/).

**Entorno de prueba**
| Elemento | Valor |
|---|---|
| Flutter / Dart | 3.47.4 / 3.13.3 |
| Backend | Supabase (Postgres + Realtime), sin Supabase Auth |
| API externa | Open-Meteo (gratuita, sin llave) |
| Mapa | flutter_map + OpenStreetMap / OpenTopoMap |
| Dispositivo A (andinista) | _pendiente: modelo / Android_ |
| Dispositivo B (rescatista) | _pendiente: modelo / Android_ |
| APK | `build/app/outputs/flutter-apk/app-release.apk` |

**Estado:** ✅ verificado · ⏳ pendiente de probar en dispositivo · ❌ falla

### Verificación automática (ya ejecutada)
| Prueba | Comando | Resultado |
|---|---|---|
| Análisis estático | `flutter analyze` | ✅ No issues found |
| Pruebas unitarias (detector de caídas + API de clima) | `flutter test` | ✅ 9/9 pruebas pasan |
| Compilación del APK por terminal | `scripts\build_apk.ps1` (`flutter build apk --release --dart-define-from-file=env.json`) | ✅ `app-release.apk` (54,6 MB) con las llaves de Supabase, 16/12/2026 |
| Login andinista por RPC | `POST /rest/v1/rpc/iniciar_sesion` (andinista / 1234) | ✅ devuelve `{"id":"andinista","rol":"andinista"}` |
| Login rescatista por RPC | `POST /rest/v1/rpc/iniciar_sesion` (rescatista / 4321) | ✅ devuelve `{"id":"rescatista","rol":"rescatista"}` |
| PIN incorrecto | `iniciar_sesion` (andinista / 0000) | ✅ devuelve `[]`, la app muestra "Usuario o PIN incorrectos" |
| Tabla de usuarios protegida | `GET /rest/v1/usuarios` con la llave pública | ✅ `permission denied` (el PIN no se expone) |
| Tablas del chat, posiciones, eventos y logs | `GET` en cada tabla, `POST` en `logs` | ✅ HTTP 200 y 201 |
| Refugios cargados | `GET /rest/v1/refugios` | ✅ 5 refugios |
| API de clima | `GET api.open-meteo.com` en el Refugio Whymper | ✅ responde temperatura y viento; la URL de falla forzada responde 404 |

---

## 1. Entrar por rol
```gherkin
Escenario: Entrar por rol
  Dado que estoy en la pantalla de inicio de sesión
  Cuando elijo el rol "Andinista" e ingreso el PIN correcto
  Entonces veo la interfaz del andinista con sensor, GPS y detección de caídas
  Y cuando entro con el rol "Rescatista" veo el mapa, el clima y el chat
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| En el teléfono A elegí "Andinista" y usé el PIN 1234. En el B elegí "Rescatista" y usé el PIN 4321. También probé un PIN incorrecto. | ⏳ | `docs/evidencias/01-login-andinista.png`, `01-login-rescatista.png`, `01-pin-incorrecto.png` |

## 2. Salir del rol
```gherkin
Escenario: Salir del rol
  Dado que el andinista inició sesión y comparte su posición
  Cuando pulsa el botón "Salir" y confirma
  Entonces vuelve al inicio de sesión
  Y la aplicación deja de enviar posiciones
  Y se guarda el evento "salida"
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Pulsé el ícono de salir y confirmé. En Supabase revisé que en `posiciones` no se agregan más filas después de la hora de salida. En `eventos` aparece `salida` y en `logs` el mensaje "Se detuvo el envío de posiciones". | ⏳ | `02-dialogo-salir.png`, `02-tabla-posiciones.png` |

## 3. Lectura del sensor
```gherkin
Escenario: Lectura del sensor
  Dado que el andinista tiene su pantalla abierta
  Cuando el teléfono se mueve
  Entonces la lectura del acelerómetro (X, Y, Z y g total) se actualiza en vivo
  Y se indica si la lectura es "REAL" o "FICTICIO"
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Moví el teléfono y vi cambiar X, Y, Z, el valor total en g y el gráfico. La etiqueta indica **REAL** en un teléfono físico y **FICTICIO** si no hay sensor (la app cambia a datos simulados a los 2 s). | ⏳ | `03-sensor-real.png`, `03-sensor-ficticio.png` |

## 4. Posible caída
```gherkin
Escenario: Posible caída
  Dado que el andinista tiene su pantalla abierta
  Cuando el acelerómetro detecta una caída o pulsa "Simular caída"
  Entonces aparece una cuenta regresiva de 20 segundos con el botón "Estoy bien"
  Y se guarda el evento "posible_caida"
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| a) Pulsé **Simular caída**. b) Dejé caer el teléfono sobre una cama: la caída libre (< 0,45 g) seguida de un impacto (> 2,5 g) en menos de 1,2 s activa la detección. La lógica también está cubierta por `test/detector_caida_test.dart`. | ⏳ (lógica ✅ con pruebas unitarias) | `04-cuenta-regresiva.png`, `04-evento-posible-caida.png` |

## 5. El andinista está bien
```gherkin
Escenario: El andinista está bien
  Dado que la cuenta regresiva está en curso
  Cuando el andinista pulsa "Estoy bien"
  Entonces la cuenta se detiene
  Y se guarda el evento "estoy_bien"
  Y no se avisa al rescatista
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Durante la cuenta pulsé **ESTOY BIEN**. El andinista ve el mensaje "No se avisó al rescatista". El teléfono del rescatista no muestra aviso y el chat no recibe ninguna alerta. | ⏳ | `05-estoy-bien.png`, `05-rescatista-sin-aviso.png` |

## 6. Sin respuesta
```gherkin
Escenario: Sin respuesta
  Dado que la cuenta regresiva está en curso
  Y nadie pulsa "Estoy bien"
  Cuando la cuenta llega a cero
  Entonces se guarda el evento "caida_sin_respuesta" con la posición
  Y el rescatista ve un aviso en su pantalla
  Y en el chat aparece una alerta
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Dejé que la cuenta llegara a 0. En el teléfono del rescatista apareció el aviso rojo "¡Posible caída sin respuesta!" (con vibración) y una alerta en el chat. En `eventos` quedó una fila `caida_sin_respuesta` con latitud y longitud. El aviso desaparece al pulsar **Atendida**. | ⏳ | `06-aviso-rescatista.png`, `06-alerta-chat.png`, `06-evento-bd.png` |

## 7. Seguimiento en el mapa
```gherkin
Escenario: Seguimiento en el mapa
  Dado que el andinista concedió el permiso de ubicación
  Cuando pasan 15 segundos
  Entonces su posición se guarda en Supabase
  Y el marcador se mueve en el mapa del rescatista sin recargar la pantalla
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Caminé con el teléfono A, o cambié la ubicación en *Extended controls → Location* del emulador. Cada 15 s se agrega una fila en `posiciones`. En el teléfono B el marcador se desliza con animación y se dibuja el recorrido, sin recargar la pantalla. | ⏳ | `07-mapa-antes.png`, `07-mapa-despues.png`, `07-tabla-posiciones.png` |

## 8. Permiso denegado
```gherkin
Escenario: Permiso denegado
  Dado que el andinista inicia sesión
  Cuando deniega el permiso de ubicación
  Entonces ve un mensaje que explica que se necesita el permiso
  Y botones para concederlo o abrir los ajustes
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Denegué el permiso en el diálogo de Android. Apareció la tarjeta "Se necesita tu ubicación" con los botones **Conceder permiso** y **Abrir ajustes**. Se registró el evento `permiso_denegado`. Al conceder el permiso desde Ajustes y volver a la app, el seguimiento empieza solo. | ⏳ | `08-permiso-denegado.png` |

## 9. Consulta del clima
```gherkin
Escenario: Consulta del clima
  Dado que el rescatista ve la posición del andinista
  Cuando pulsa "Clima"
  Entonces se muestran la temperatura y el viento en esa posición
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| En el mapa pulsé **Clima**. Se muestran la temperatura, la sensación térmica, el viento (km/h, dirección y ráfagas) y la condición, todo de Open-Meteo. La conversión de la respuesta está cubierta por `test/clima_repository_test.dart`. | ⏳ (lógica ✅) | `09-clima.png` |

## 10. Falla de la API del clima
```gherkin
Escenario: Falla de la API del clima
  Dado que la API del clima no responde o devuelve error
  Cuando el rescatista consulta el clima
  Entonces se muestra un mensaje de error con opción de reintentar
  Y se registra un log de nivel "error"
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| a) Activé **Modo prueba: forzar falla de la API** (consulta una URL inválida y devuelve HTTP 404). b) Activé el modo avión. En ambos casos apareció la tarjeta roja de error con **Reintentar**, y en la Bitácora del sistema el log `ERROR [clima]`. Las pruebas unitarias cubren el error HTTP, la falta de red y el modo de falla forzada. | ⏳ (lógica ✅) | `10-error-clima.png`, `10-log-error.png` |

## 11. Mensajes en tiempo real
```gherkin
Escenario: Mensajes en tiempo real
  Dado que el andinista y el rescatista tienen el chat abierto en dispositivos distintos
  Cuando uno envía un mensaje
  Entonces el mensaje aparece en el otro dispositivo sin recargar
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Con el chat abierto en A y en B, envié mensajes en ambos sentidos. Cada mensaje aparece en el otro teléfono en menos de 1 s, con animación, gracias a Supabase Realtime. | ⏳ | `11-chat-a.png`, `11-chat-b.png` |

## 12. Historial y mensajes del sistema
```gherkin
Escenario: Historial y mensajes del sistema
  Dado que se usaron las funciones anteriores
  Cuando abro "Bitácora"
  Entonces veo el historial de eventos destacados
  Y los mensajes del sistema (logs) guardados en Supabase
  Y al reabrir el chat se conserva el historial de mensajes
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Abrí **Bitácora → Eventos** y **Bitácora → Sistema**. Luego cerré sesión, volví a entrar y el chat seguía con su historial. Revisé las tablas `mensajes`, `eventos` y `logs` en Supabase. | ⏳ | `12-bitacora-eventos.png`, `12-bitacora-sistema.png`, `12-tablas-supabase.png` |
