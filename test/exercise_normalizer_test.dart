import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/utils/exercise_normalizer.dart';

void main() {
  group('ExerciseNormalizer', () {
    test('agrupa errores conocidos de escritura', () {
      expect(
        ExerciseNormalizer.canonicalName('curl atrás del torzo'),
        'Curl de bíceps inclinado con mancuernas',
      );
      expect(
        ExerciseNormalizer.canonicalName('curl atras del torso'),
        'Curl de bíceps inclinado con mancuernas',
      );
    });

    test('conserva variantes que no son anotaciones seguras', () {
      expect(
        ExerciseNormalizer.canonicalName('Sentadilla con barra'),
        'Sentadilla con barra',
      );
    });

    test('separa una anotación de dolor del nombre principal', () {
      const original = 'Brazo (lesión hombro)';
      expect(ExerciseNormalizer.canonicalName(original), 'Brazo');
      expect(ExerciseNormalizer.annotationFor(original), 'lesión hombro');
    });

    test('ignora acentos al generar la clave', () {
      expect(
        ExerciseNormalizer.keyFor('Abductores'),
        ExerciseNormalizer.keyFor('Abductóres'),
      );
    });

    test('normaliza familias y variantes del historial', () {
      expect(
        ExerciseNormalizer.canonicalName('Abdominales acostado'),
        'Abdominales',
      );
      expect(
        ExerciseNormalizer.canonicalName('Abdominales sentado'),
        'Abdominales',
      );
      expect(
        ExerciseNormalizer.canonicalName('Abdominales (abs)'),
        'Abdominales',
      );
      expect(ExerciseNormalizer.canonicalName('Aductores (#3)'), 'Aductores');
      expect(ExerciseNormalizer.canonicalName('Aducptores'), 'Aductores');
      expect(
        ExerciseNormalizer.canonicalName('Antebrazo invertido'),
        'Antebrazo con barra',
      );
      expect(
        ExerciseNormalizer.canonicalName('Peck deck'),
        'Apertura de pecho',
      );
      expect(
        ExerciseNormalizer.canonicalName('Aperturas inversisas'),
        'Deltoides posteriores',
      );
      expect(
        ExerciseNormalizer.canonicalName('Curl bíceps atrás del torzo'),
        'Curl de bíceps inclinado con mancuernas',
      );
      expect(
        ExerciseNormalizer.canonicalName('Sentadilla búlgara en Smith'),
        'Sentadilla búlgara en máquina Smith',
      );
      expect(
        ExerciseNormalizer.canonicalName('Tríceps con mancuernas'),
        'Press francés',
      );
      expect(
        ExerciseNormalizer.canonicalName('Pantorrillas con barra'),
        'Pantorrillas',
      );
    });

    test('quita comentarios desconocidos sin perder el nombre base', () {
      expect(
        ExerciseNormalizer.canonicalName('Press banca (barra olímpica)'),
        'Press banca',
      );
      expect(ExerciseNormalizer.sourceName('', 'Press banca'), 'Press banca');
    });

    test('rechaza registros de notas o series como ejercicios', () {
      expect(
        ExerciseNormalizer.isLikelyExerciseName('(60 lbs, 10 reps)'),
        isFalse,
      );
      expect(
        ExerciseNormalizer.isLikelyExerciseName('2 serie 120lbs 8r'),
        isFalse,
      );
      expect(
        ExerciseNormalizer.isLikelyExerciseName('Extensión de isquios'),
        isTrue,
      );
    });
  });
}
