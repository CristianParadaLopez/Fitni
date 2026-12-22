import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/stress_index_calculator.dart';
import 'training_record_context.dart';

enum TipoSerie { aproximacion, efectiva }

class WorkoutSet {
  final TrainingRecordContext context;
  String? get exerciseDefinitionId => context.exerciseDefinitionId;
  String? get equipmentId => context.equipmentId;
  double? get actualRpe => context.actualRpe ?? rpe;

  final String? id;
  final DateTime fecha;
  final String rutina;
  final String ejercicio;
  final String? ejercicioCanonico;
  final String? ejercicioOriginal;
  final String grupoMuscular;
  final int? serieNum;
  final TipoSerie tipoSerie;
  final double? pesoLbs;
  final String? pesoNotas;
  final int? reps;
  final int? rir;
  final double? rpe;
  final double stressIndex;
  final double? descansoMin;
  final String? ajusteTecnicoDolor;
  final String? notasOriginales;
  final int? segmentoSerie;

  const WorkoutSet({
    this.context = const TrainingRecordContext.empty(),
    this.id,
    required this.fecha,
    required this.rutina,
    required this.ejercicio,
    this.ejercicioCanonico,
    this.ejercicioOriginal,
    required this.grupoMuscular,
    this.serieNum,
    this.tipoSerie = TipoSerie.efectiva,
    this.pesoLbs,
    this.pesoNotas,
    this.reps,
    this.rir,
    this.rpe,
    required this.stressIndex,
    this.descansoMin,
    this.ajusteTecnicoDolor,
    this.notasOriginales,
    this.segmentoSerie,
  });

  factory WorkoutSet.create({
    String? id,
    TrainingRecordContext context = const TrainingRecordContext.empty(),
    required DateTime fecha,
    required String rutina,
    required String ejercicio,
    String? ejercicioCanonico,
    String? ejercicioOriginal,
    required String grupoMuscular,
    int? serieNum,
    TipoSerie tipoSerie = TipoSerie.efectiva,
    double? pesoLbs,
    String? pesoNotas,
    int? reps,
    int? rir,
    double? rpe,
    double? descansoMin,
    String? ajusteTecnicoDolor,
    String? notasOriginales,
    int segmentoSerie = 1,
  }) {
    final stressIndex = StressIndexCalculator.porSerie(rpe: rpe, rir: rir);
    return WorkoutSet(
      context: context,
      id: id,
      fecha: fecha,
      rutina: rutina,
      ejercicio: ejercicio,
      ejercicioCanonico: ejercicioCanonico,
      ejercicioOriginal: ejercicioOriginal,
      grupoMuscular: grupoMuscular,
      serieNum: serieNum,
      tipoSerie: tipoSerie,
      pesoLbs: pesoLbs,
      pesoNotas: pesoNotas,
      reps: reps,
      rir: rir,
      rpe: rpe,
      stressIndex: stressIndex,
      descansoMin: descansoMin,
      ajusteTecnicoDolor: ajusteTecnicoDolor,
      notasOriginales: notasOriginales,
      segmentoSerie: segmentoSerie,
    );
  }

  factory WorkoutSet.fromMap(Map<String, dynamic> map, String id) {
    return WorkoutSet(
      context: TrainingRecordContext.fromMap({
        ...map,
        if (map['notasOriginales'] is List)
          'sourceNotes': map['notasOriginales'],
      }),
      id: id,
      fecha: (map['fecha'] as Timestamp).toDate(),
      rutina: map['rutina'] as String? ?? '',
      ejercicio: (map['ejercicio'] as String?)?.trim() ?? '',
      ejercicioCanonico: (map['ejercicioCanonico'] as String?)?.trim(),
      ejercicioOriginal: map['ejercicioOriginal'] as String?,
      grupoMuscular: map['grupoMuscular'] as String? ?? 'Sin clasificar',
      serieNum: map['serieNum'] as int?,
      tipoSerie: map['tipoSerie'] == 'aproximacion'
          ? TipoSerie.aproximacion
          : TipoSerie.efectiva,
      pesoLbs: (map['pesoLbs'] as num?)?.toDouble(),
      pesoNotas: map['pesoNotas'] as String?,
      reps: map['reps'] as int?,
      rir: map['rir'] as int?,
      rpe: ((map['actualRpe'] ?? map['rpe']) as num?)?.toDouble(),
      stressIndex: (map['stressIndex'] as num?)?.toDouble() ?? 0,
      descansoMin: (map['descansoMin'] as num?)?.toDouble(),
      ajusteTecnicoDolor: map['ajusteTecnicoDolor'] as String?,
      notasOriginales: map['notasOriginales'] is List
          ? (map['notasOriginales'] as List).join('\n')
          : map['notasOriginales'] as String?,
      segmentoSerie: (map['segmentoSerie'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
    ...context.toMap(),
    'fecha': Timestamp.fromDate(fecha),
    'rutina': rutina,
    'ejercicio': ejercicio,
    'ejercicioCanonico': ejercicioCanonico,
    'ejercicioOriginal': ejercicioOriginal,
    'grupoMuscular': grupoMuscular,
    'serieNum': serieNum,
    'tipoSerie': tipoSerie.name,
    'pesoLbs': pesoLbs,
    'pesoNotas': pesoNotas,
    'reps': reps,
    'rir': rir,
    'rpe': rpe,
    'stressIndex': stressIndex,
    'descansoMin': descansoMin,
    'ajusteTecnicoDolor': ajusteTecnicoDolor,
    'notasOriginales': context.toMap()['sourceNotes'] ?? notasOriginales,
    'segmentoSerie': segmentoSerie,
  };
}
