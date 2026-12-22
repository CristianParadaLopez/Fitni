import 'dart:convert';
import '../data/exercise_record_ids.dart';
import 'package:flutter/services.dart';
import '../utils/exercise_normalizer.dart';
import '../data/exercise_animation_assets.dart';

/// Biblioteca local: no representa ni modifica las series históricas.
class ExerciseDefinition {
  final String id;
  String get recordId => exerciseRecordId(id);
  final String nombre;
  final String grupoMuscular;
  final String equipo;
  final List<String> imagenes;
  final List<String> instrucciones;

  const ExerciseDefinition({
    required this.id,
    required this.nombre,
    required this.grupoMuscular,
    required this.equipo,
    required this.imagenes,
    required this.instrucciones,
  });

  factory ExerciseDefinition.fromMap(Map<String, dynamic> map) {
    return ExerciseDefinition(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      grupoMuscular: map['grupoMuscular'] as String,
      equipo: map['equipo'] as String,
      imagenes: List<String>.from(map['imagenes'] as List),
      instrucciones: List<String>.from(map['instrucciones'] as List),
    );
  }

  /// Conserva las claves musculares que ya usa el historial de la aplicación.
  String get grupoMuscularRegistro =>
      const {
        'Bíceps': 'Biceps',
        'Tríceps': 'Triceps',
        'Cuádriceps': 'Cuadriceps',
        'Glúteo': 'Gluteo',
        'Deltoides lateral': 'Deltoides Lateral',
        'Deltoides anterior': 'Deltoides Anterior',
      }[grupoMuscular] ??
      grupoMuscular;

  /// Relación visual local: también funciona con rutinas guardadas anteriormente.
  String? get animacionAsset => exerciseAnimationAssets[id];
  String? get animacionNota => exerciseAnimationNotes[id];

  bool matches(String query) {
    final key = ExerciseNormalizer.normalizeKey(query);
    return ExerciseNormalizer.normalizeKey(
      '$nombre $grupoMuscular $equipo',
    ).contains(key);
  }

  static Future<List<ExerciseDefinition>> loadBundled() async {
    final text = await rootBundle.loadString('assets/exercises/catalogo.json');
    final data = jsonDecode(text) as List;
    return data
        .map(
          (item) => ExerciseDefinition.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(growable: false);
  }
}
