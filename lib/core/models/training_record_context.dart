/// Contexto aditivo de series nuevas e históricas. Nunca completa datos ausentes.
class TrainingRecordContext {
  final Map<String, dynamic> _fields;
  const TrainingRecordContext.empty() : _fields = const {};

  TrainingRecordContext.fromMap(Map<String, dynamic> map)
    : _fields = Map.unmodifiable({
        for (final key in _keys)
          if (map.containsKey(key)) key: map[key],
      });

  static const _keys = {
    'schemaVersion',
    'importRunId',
    'reviewQuestionIds',
    'reviewMetricPolicy',
    'fechaDia',
    'metricEligibility',
    'rpeRange',
    'partialReps',
    'sessionId',
    'exerciseDefinitionId',
    'visualDefinitionId',
    'familyId',
    'gymId',
    'equipmentId',
    'equipmentDisplayName',
    'equipmentCandidateId',
    'comparabilityKey',
    'comparisonVerified',
    'sourceKeepId',
    'sourceContentHash',
    'sourceLine',
    'dateSource',
    'datePrecision',
    'timezone',
    'load',
    'pesoRegistrado',
    'segments',
    'setOrder',
    'actualRpe',
    'targetRpe',
    'targetReps',
    'assistanceReps',
    'assistanceScope',
    'holdSeconds',
    'annotations',
    'anotacionPrevia',
    'revisionNecesaria',
    'completed',
    'sourceNotes',
  };

  String? _string(String key) {
    final value = _fields[key];
    return value is String && value.trim().isNotEmpty ? value : null;
  }

  String? get sessionId => _string('sessionId');
  String? get exerciseDefinitionId => _string('exerciseDefinitionId');
  String? get equipmentId => _string('equipmentId');
  String? get gymId => _string('gymId');
  String? get comparabilityKey => _string('comparabilityKey');
  String? get sourceKeepId => _string('sourceKeepId');
  double? get actualRpe => (_fields['actualRpe'] as num?)?.toDouble();
  double? get targetRpe => (_fields['targetRpe'] as num?)?.toDouble();
  int? get targetReps => (_fields['targetReps'] as num?)?.toInt();
  int? get assistanceReps => (_fields['assistanceReps'] as num?)?.toInt();
  bool get completed => _fields['completed'] != false;
  bool get needsReview => _fields['revisionNecesaria'] == true;
  bool get comparisonVerified => _fields['comparisonVerified'] == true;

  List<WorkoutSegment> get segments =>
      (_fields['segments'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => WorkoutSegment(Map<String, dynamic>.from(s)))
          .toList(growable: false);

  /// La coincidencia por nombre no demuestra que dos cargas sean comparables.
  bool canCompareWith(TrainingRecordContext other) =>
      completed &&
      other.completed &&
      !needsReview &&
      !other.needsReview &&
      comparisonVerified &&
      other.comparisonVerified &&
      exerciseDefinitionId != null &&
      exerciseDefinitionId == other.exerciseDefinitionId &&
      comparabilityKey != null &&
      comparabilityKey == other.comparabilityKey &&
      gymId != null &&
      equipmentId != null &&
      gymId == other.gymId &&
      equipmentId == other.equipmentId;

  /// Conserva también null explícito: un objetivo desconocido sigue desconocido.
  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_fields);
}

/// Un segmento pertenece a una serie física; no aumenta el contador de series.
class WorkoutSegment {
  final Map<String, dynamic> _fields;
  WorkoutSegment(Map<String, dynamic> fields)
    : _fields = Map.unmodifiable(fields);

  int? get reps => (_fields['reps'] as num?)?.toInt();
  WorkoutLoad? get load => _fields['load'] is Map
      ? WorkoutLoad(Map<String, dynamic>.from(_fields['load'] as Map))
      : null;
  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_fields);
}

/// El valor anotado y el cálculo derivado no son intercambiables.
class WorkoutLoad {
  final Map<String, dynamic> _fields;
  WorkoutLoad(Map<String, dynamic> fields) : _fields = Map.unmodifiable(fields);
  double? get recordedValue =>
      ((_fields['recordedValue'] ?? _fields['value']) as num?)?.toDouble();
  String? get recordedUnit =>
      (_fields['recordedUnit'] ?? _fields['unit']) as String?;
  double? get totalExternalLoadLbs =>
      (_fields['totalExternalLoadLbs'] as num?)?.toDouble();
  double? get perDumbbellLbs => (_fields['perDumbbellLbs'] as num?)?.toDouble();
  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_fields);
}
