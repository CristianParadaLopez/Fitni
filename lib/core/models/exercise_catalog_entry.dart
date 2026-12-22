import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/exercise_normalizer.dart';
import 'workout_set.dart';

class ExerciseCatalogEntry {
  final String id;
  final String? exerciseDefinitionId;
  final String nombre;
  final String grupoMuscular;
  final List<String> alias;
  final int totalSeries;
  final DateTime? ultimaFecha;

  const ExerciseCatalogEntry({
    required this.id,
    this.exerciseDefinitionId,
    required this.nombre,
    required this.grupoMuscular,
    required this.alias,
    required this.totalSeries,
    required this.ultimaFecha,
  });

  bool get tieneAlias => alias.isNotEmpty;

  factory ExerciseCatalogEntry.fromSets(String key, List<WorkoutSet> sets) {
    final names =
        sets
            .map(
              (set) => ExerciseNormalizer.sourceName(
                set.ejercicioOriginal ?? '',
                set.ejercicio,
              ),
            )
            .toSet()
            .toList()
          ..sort();
    final canonical = sets
        .map(
          (set) => ExerciseNormalizer.sourceName(
            set.ejercicioOriginal ?? '',
            set.ejercicio,
          ),
        )
        .map(ExerciseNormalizer.canonicalName)
        .firstWhere((name) => name.isNotEmpty, orElse: () => key);
    final groups = sets
        .map(
          (set) => ExerciseNormalizer.canonicalMuscleGroup(
            ExerciseNormalizer.sourceName(
              set.ejercicioOriginal ?? '',
              set.ejercicio,
            ),
            set.grupoMuscular,
          ),
        )
        .where((group) => group.trim().isNotEmpty)
        .toList();
    final group = groups.isEmpty ? 'Sin clasificar' : _mostCommon(groups);
    final dates = sets.map((set) => set.fecha).toList()..sort();

    return ExerciseCatalogEntry(
      id: key,
      nombre: canonical,
      grupoMuscular: group,
      alias: names
          .where((name) {
            return ExerciseNormalizer.keyFor(name) == key && name != canonical;
          })
          .toList(growable: false),
      totalSeries: sets.length,
      ultimaFecha: dates.isEmpty ? null : dates.last,
    );
  }

  factory ExerciseCatalogEntry.fromMap(Map<String, dynamic> map, String id) {
    final timestamp = map['ultimaFecha'];
    return ExerciseCatalogEntry(
      id: id,
      exerciseDefinitionId: map['exerciseDefinitionId'] as String?,
      nombre: map['nombre'] as String? ?? id,
      grupoMuscular: map['grupoMuscular'] as String? ?? 'Sin clasificar',
      alias: (map['alias'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      totalSeries: (map['totalSeries'] as num?)?.toInt() ?? 0,
      ultimaFecha: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() => {
    if (exerciseDefinitionId != null)
      'exerciseDefinitionId': exerciseDefinitionId,
    'nombre': nombre,
    'grupoMuscular': grupoMuscular,
    'alias': alias,
    'totalSeries': totalSeries,
    'ultimaFecha': ultimaFecha == null
        ? null
        : Timestamp.fromDate(ultimaFecha!),
    'actualizadoEn': FieldValue.serverTimestamp(),
  };

  static String _mostCommon(List<String> values) {
    final counts = <String, int>{};
    for (final value in values) {
      counts[value] = (counts[value] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }
}
