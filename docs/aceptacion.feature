# language: es
Característica: CNT Routes - andinista y rescatista conectados por Starlink
  Como rescatista que guarda el refugio
  quiero ver la posición del andinista, el clima y recibir alertas de caída
  para poder rescatarlo a tiempo.

  Antecedentes:
    Dado que la app está instalada y Supabase está configurado
    Y existen los usuarios "andinista" (PIN 1234) y "rescatista" (PIN 4321)

  Escenario: 1. Entrar por rol
    Dado que estoy en la pantalla de inicio de sesión
    Cuando elijo el rol "Andinista" e ingreso el PIN correcto
    Entonces veo la interfaz del andinista con sensor, GPS y detección de caídas
    Y cuando entro con el rol "Rescatista" veo el mapa, el clima y el chat

  Escenario: 2. Salir del rol
    Dado que el andinista inició sesión y comparte su posición
    Cuando pulsa el botón "Salir" y confirma
    Entonces vuelve al inicio de sesión
    Y la aplicación deja de enviar posiciones
    Y se guarda el evento "salida"

  Escenario: 3. Lectura del sensor
    Dado que el andinista tiene su pantalla abierta
    Cuando el teléfono se mueve
    Entonces la lectura del acelerómetro (X, Y, Z y g total) se actualiza en vivo
    Y se indica si la lectura es "REAL" o "FICTICIO"

  Escenario: 4. Posible caída
    Dado que el andinista tiene su pantalla abierta
    Cuando el acelerómetro detecta una caída o pulsa "Simular caída"
    Entonces aparece una cuenta regresiva de 20 segundos con el botón "Estoy bien"
    Y se guarda el evento "posible_caida"

  Escenario: 5. El andinista está bien
    Dado que la cuenta regresiva está en curso
    Cuando el andinista pulsa "Estoy bien"
    Entonces la cuenta se detiene
    Y se guarda el evento "estoy_bien"
    Y no se avisa al rescatista

  Escenario: 6. Sin respuesta
    Dado que la cuenta regresiva está en curso
    Y nadie pulsa "Estoy bien"
    Cuando la cuenta llega a cero
    Entonces se guarda el evento "caida_sin_respuesta" con la posición
    Y el rescatista ve un aviso en su pantalla
    Y en el chat aparece una alerta

  Escenario: 7. Seguimiento en el mapa
    Dado que el andinista concedió el permiso de ubicación
    Cuando pasan 15 segundos
    Entonces su posición se guarda en Supabase
    Y el marcador se mueve en el mapa del rescatista sin recargar la pantalla

  Escenario: 8. Permiso denegado
    Dado que el andinista inicia sesión
    Cuando deniega el permiso de ubicación
    Entonces ve un mensaje que explica que se necesita el permiso
    Y botones para concederlo o abrir los ajustes

  Escenario: 9. Consulta del clima
    Dado que el rescatista ve la posición del andinista
    Cuando pulsa "Clima"
    Entonces se muestran la temperatura y el viento en esa posición

  Escenario: 10. Falla de la API del clima
    Dado que la API del clima no responde o devuelve error
    Cuando el rescatista consulta el clima
    Entonces se muestra un mensaje de error con opción de reintentar
    Y se registra un log de nivel "error"

  Escenario: 11. Mensajes en tiempo real
    Dado que el andinista y el rescatista tienen el chat abierto en dispositivos distintos
    Cuando uno envía un mensaje
    Entonces el mensaje aparece en el otro dispositivo sin recargar

  Escenario: 12. Historial y mensajes del sistema
    Dado que se usaron las funciones anteriores
    Cuando abro "Bitácora"
    Entonces veo el historial de eventos destacados
    Y los mensajes del sistema (logs) guardados en Supabase
    Y al reabrir el chat se conserva el historial de mensajes
