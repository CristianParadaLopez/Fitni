# Fitni

Aplicación Flutter para registrar entrenamientos y seguir el progreso personal.

## Desarrollo

Requisitos: Flutter/Dart y acceso al proyecto Firebase configurado para la aplicación.

```powershell
flutter pub get
flutter run -d edge
flutter test
flutter analyze
flutter build web
```

La configuración cliente de Firebase está en `lib/firebase_options.dart`; Android también usa `android/app/google-services.json`. No incluyas cuentas de servicio, claves privadas, datos personales ni respaldos en el repositorio.

## Estructura

- `lib/`: aplicación Flutter.
- `assets/exercises/`: catálogo y recursos de ejercicios.
- `firebase/`: reglas e índices de Firestore.
- `test/`: pruebas unitarias y de interfaz.

Los datos de entrenamiento pertenecen a cada usuario autenticado y se guardan en Firestore; no forman parte del código fuente.
