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
| Dispositivo A (ambos roles) | TECNO LH7n · Android 14 · instalado y controlado por depuración inalámbrica (`adb` por Wi-Fi) |
| Dispositivo B (rescatista) | _pendiente: segundo teléfono para mapa en vivo y chat entre dispositivos_ |
| Fecha de prueba | 16/12/2026, 15:50–15:57 (hora de Ecuador) |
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
| Instalé el APK y controlé el teléfono desde la PC por `adb` inalámbrico. Elegí "Andinista" con el PIN 1234; después de salir, "Rescatista" con el PIN 4321. El PIN incorrecto lo probé contra la RPC `iniciar_sesion`. | ✅ El andinista entró a "Ascenso" (sensor, GPS, caídas). El rescatista entró a "Refugio" (mapa, clima, chat). Un PIN incorrecto devuelve `[]` en la RPC. | `01-pantalla-login.png`, `01-login-andinista.png`, `06-aviso-rescatista.png` |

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
| Con el seguimiento activo pulsé el ícono de salir y confirmé. Esperé 40 s y consulté `posiciones`, `eventos` y `logs` en Supabase. | ✅ Evento `salida` a las 20:55:09 UTC con el log "Se detuvo el envío de posiciones (10 enviadas)". La última posición es de las 20:55:01; hasta la consulta de las 20:55:51 no llegó ninguna otra (tocaban 20:55:16, :31 y :46). | `02-dialogo-salir.png`, `02-despues-de-salir.png` |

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
| Abrí la pantalla del andinista en el teléfono físico y comparé capturas sucesivas: X pasó de −0.05 a −0.06 y −0.09, e Y de 1.20 a 1.18, con el gráfico avanzando. La app cambia a datos simulados si no recibe nada del sensor en 2 s. | ✅ Etiqueta **REAL** y "Sensor físico del teléfono": X −0.05, Y 1.20, Z 9.76 m/s², 1.00 g, actualizándose en vivo (log `Acelerómetro en modo REAL`). El modo FICTICIO está implementado para equipos sin sensor, pero no se capturó porque el teléfono sí tiene acelerómetro. | `03-sensor-real.png` |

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
| Pulsé **Simular caída**. La detección real (caída libre < 0,45 g seguida de un impacto > 2,5 g en menos de 1,2 s) la cubre `test/detector_caida_test.dart` (5 casos ✅). | ✅ Con "Simular caída" apareció "Caída simulada" con la cuenta en curso y el botón ESTOY BIEN. Se guardó el evento `posible_caida` con la posición. La detección por movimiento real está cubierta por las pruebas unitarias. | `04-cuenta-regresiva.png`, `12-bitacora-eventos.png` |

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
| Durante la cuenta pulsé **ESTOY BIEN**. Revisé el panel, el chat y la tabla `eventos`. | ✅ Apareció "Confirmaste que estás bien. No se avisó al rescatista." Se guardó el evento `estoy_bien` ("Respondió con 12 s restantes") y no hubo mensaje de alerta en el chat. | `05-estoy-bien.png`, `12-bitacora-eventos.png` |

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
| Volví a simular la caída y no respondí. Revisé el panel del andinista, el chat y la tabla `eventos`. Después entré como rescatista en el mismo teléfono. | ✅ Evento `caida_sin_respuesta` (−0.2109787, −78.488023) a las 15:54:27. En el chat apareció "ALERTA DEL SISTEMA". Al entrar como rescatista se muestra el aviso "¡Posible caída sin respuesta!" con los botones Ver en mapa y Atendida. | `06-sin-respuesta-andinista.png`, `06-alerta-chat.png`, `06-aviso-rescatista.png` |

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
| Concedí el permiso ("Mientras la app está en uso"), esperé 35 s y consulté la tabla `posiciones`. Luego abrí el mapa del rescatista. | ✅ Guardado cada 15 s: filas a las 20:52:47, 20:53:01 y 20:53:16 UTC; la app muestra "Posiciones enviadas: 3" y luego 10. El rescatista ve el marcador y el recorrido en el mapa. ⏳ Falta ver el marcador moverse en vivo en un segundo teléfono. | `07-seguimiento-gps.png`, `06-aviso-rescatista.png` |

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
| Al primer ingreso del andinista pulsé "No permitir" en el diálogo de Android. Luego pulsé **Conceder permiso**. | ✅ Al pulsar "No permitir" apareció "Se necesita tu ubicación" con su explicación y los botones Conceder permiso y Abrir ajustes. Se guardó el evento `permiso_denegado`. Con "Conceder permiso" volvió a salir el diálogo de Android y, al aceptar, empezó el seguimiento. | `08-permiso-denegado.png`, `08-permiso-denegado-botones.png` |

## 9. Consulta del clima
```gherkin
Escenario: Consulta del clima
  Dado que el rescatista ve la posición del andinista
  Cuando pulsa "Clima"
  Entonces se muestran la temperatura y el viento en esa posición
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Como rescatista, en el mapa pulsé **Clima** (Open-Meteo). La conversión de la respuesta también la cubre `test/clima_repository_test.dart`. | ✅ En la posición del andinista: 18.6 °C (sensación 17.8 °C), viento 10 km/h NE, ráfagas 34, llovizna. | `09-clima.png` |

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
| Activé **Modo prueba: forzar falla de la API** (consulta una URL inválida) y pulsé **Clima**. Las pruebas unitarias también cubren el error HTTP, la falta de red y el modo de falla forzada. | ✅ Con el modo de prueba activo apareció "No se pudo consultar el clima. El servicio de clima respondió con un error (HTTP 404)" con Reintentar. Se registró el log `ERROR [clima] Falla de la API del clima`. | `10-error-clima.png`, `12-bitacora-sistema.png` |

## 11. Mensajes en tiempo real
```gherkin
Escenario: Mensajes en tiempo real
  Dado que el andinista y el rescatista tienen el chat abierto en dispositivos distintos
  Cuando uno envía un mensaje
  Entonces el mensaje aparece en el otro dispositivo sin recargar
```
| Cómo lo probé | Resultado | Evidencia |
|---|---|---|
| Pendiente: abrir el chat en dos teléfonos a la vez y enviar mensajes en ambos sentidos. | ⏳ El historial muestra mensajes de ambos roles ("Holaaa" a las 15:41 y "Como estas bro xD" a las 15:42), pero falta capturar los dos teléfonos con el chat abierto a la vez. | `06-alerta-chat.png` (historial); pendientes `11-chat-a.png`, `11-chat-b.png` |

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
| Abrí **Bitácora → Eventos** y **Bitácora → Sistema**, y consulté la tabla `eventos` en Supabase. El chat, al abrirse, cargó los mensajes de una sesión anterior. | ✅ Bitácora con 13 eventos (ingreso, permisos, posible caída, estoy bien, caída sin respuesta) y 27 mensajes del sistema con niveles INFO/AVISO/ERROR. El chat conserva el historial de sesiones anteriores. | `12-bitacora-eventos.png`, `12-bitacora-sistema.png`, `06-alerta-chat.png` |
