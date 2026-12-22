import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/models/training_record_context.dart';
import 'package:looksmuxcle/core/models/workout_set.dart';

void main() {
  Map<String, dynamic> legacy() => {
    'fecha': Timestamp.fromDate(DateTime(2023, 11, 8)),
    'ejercicio': 'Press banca (dolor hombro)',
    'rutina': 'Pecho',
    'reps': 8,
    'pesoLbs': 60,
  };

  test('lee documentos antiguos sin inventar objetivos ni identidad', () {
    final set = WorkoutSet.fromMap(legacy(), 'old');
    expect(set.ejercicio, 'Press banca (dolor hombro)');
    expect(set.exerciseDefinitionId, isNull);
    expect(set.context.targetRpe, isNull);
    expect(set.actualRpe, isNull);
    expect(set.context.segments, isEmpty);
    expect(set.context.canCompareWith(set.context), isFalse);
  });

  test(
    'preserva fuente, segmentos, objetivos nulos y anotaciones al serializar',
    () {
      final map = {
        ...legacy(),
        'exerciseDefinitionId': 'press_barra',
        'gymId': 'chteos',
        'sourceKeepId': 'keep_1',
        'sourceLine': 3,
        'actualRpe': 9,
        'importRunId': 'keep_original',
        'ejercicioOriginal': '  Press banca (dolor)  ',
        'targetRpe': null,
        'targetReps': null,
        'notasOriginales': ['1 serie 50lbs 8r', '(60lbs 9r @9)'],
        'anotacionPrevia': '1 serie 50lbs 8r',
        'segments': [
          {
            'reps': 9,
            'load': {'value': 60, 'unit': 'lb', 'totalExternalLoadLbs': 105},
          },
          {
            'reps': 3,
            'load': {'value': 40, 'unit': 'lb'},
          },
        ],
      };
      final set = WorkoutSet.fromMap(map, 'new');
      expect(set.actualRpe, 9);
      expect(set.context.targetRpe, isNull);
      expect(set.context.segments, hasLength(2));
      expect(set.context.segments.first.load!.recordedValue, 60);
      expect(set.context.segments.first.load!.totalExternalLoadLbs, 105);
      final restored = set.toMap();
      for (final key in [
        'ejercicioOriginal',
        'importRunId',
        'segments',
        'sourceKeepId',
        'targetRpe',
        'notasOriginales',
        'anotacionPrevia',
      ]) {
        expect(restored[key], map[key], reason: key);
      }
    },
  );

  test('comparación requiere identidad y contexto de carga verificado', () {
    Map<String, dynamic> base() => {
      'exerciseDefinitionId': 'jalon',
      'gymId': 'gym_v_five',
      'equipmentId': 'polea_1_piso_2',
      'comparabilityKey': 'gym_v_five:polea_1_piso_2:lb',
      'comparisonVerified': true,
    };
    final a = TrainingRecordContext.fromMap(base());
    expect(a.canCompareWith(TrainingRecordContext.fromMap(base())), isTrue);
    expect(
      a.canCompareWith(
        TrainingRecordContext.fromMap({...base(), 'equipmentId': 'otra'}),
      ),
      isFalse,
    );
    expect(
      a.canCompareWith(
        TrainingRecordContext.fromMap({...base(), 'gymId': 'chteos'}),
      ),
      isFalse,
    );
    expect(
      a.canCompareWith(
        TrainingRecordContext.fromMap({...base(), 'revisionNecesaria': true}),
      ),
      isFalse,
    );
    expect(
      a.canCompareWith(
        TrainingRecordContext.fromMap({...base(), 'comparisonVerified': false}),
      ),
      isFalse,
    );
    expect(
      a.canCompareWith(
        TrainingRecordContext.fromMap({...base(), 'completed': false}),
      ),
      isFalse,
    );
  });
}
