# Animaciones anatómicas

## Fuente y alcance
La biblioteca visual usa los GIF de 180 px ofrecidos por ExerciseDB V1 /
AscendAPI en https://oss.exercisedb.dev/docs y su esquema
https://oss.exercisedb.dev/swagger (consultados el 6 de noviembre de 2026).
Las condiciones publicadas permiten proyectos personales y no comerciales,
exigen atribución a AscendAPI y restringen el material gratuito a GIF de 180 px.
No se considera una licencia comercial ni una autorización para distribuir
los archivos como una biblioteca independiente.

Se usan enlaces oficiales https://static.exercisedb.dev/media/{id}.gif para
preparar las copias locales de esta app personal. No se extraen imágenes de
openGym, Hevy ni de la captura aportada. Las afirmaciones de autoría entre
proveedores mencionadas en la investigación anterior no quedan resueltas
por esta integración: se documentan las condiciones del proveedor que sirve
los archivos, sin certificar su titularidad. Antes de comercializar o
redistribuir la app, se debe obtener una licencia adecuada del titular.

## Integración
- La relación entre el ID local del ejercicio y el ID del GIF es explícita.
  Los nombres y las instrucciones en español se conservan.
- Las miniaturas presentan el primer fotograma; abrir la ficha reproduce el
  movimiento y permite pausar/reanudar. Se respeta la reducción de movimiento
  y se pausa al pasar la app a segundo plano.
- Los recursos son locales: no hay llamadas a la API durante el entrenamiento
  ni lecturas/escrituras de Firebase para mostrar una animación.
- La misma relación local se aplica a rutinas antiguas por su ID de ejercicio.
  No se modifican documentos de rutinas, sesiones ni workoutSets.
- Las fotografías anteriores se conservan como respaldo desplegable en la
  biblioteca. No se borran los recursos originales.
- Si falta un recurso o no existe una correspondencia exacta, se muestra un
  estado sin animación; no se sustituye por otra variante del movimiento.
- Son GIF de 180 px. Ampliarlos no aumenta su resolución ni los convierte en
  modelos 3D interactivos.

La procedencia y la correspondencia de cada recurso se documentan en
animaciones_fuentes.json. Crédito visible: ExerciseDB / AscendAPI.
