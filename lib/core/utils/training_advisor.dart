class RpeRecommendation {
  final double min;
  final double max;
  final String label;
  final IntensityZone zone;

  const RpeRecommendation({
    required this.min,
    required this.max,
    required this.label,
    required this.zone,
  });
}

enum IntensityZone { veryLight, light, moderate, high, maximum }

enum RecoveryStatus { ready, caution, rest }

class MuscleAdvice {
  final RecoveryStatus status;
  final RpeRecommendation rpe;
  final String? warning;

  const MuscleAdvice({required this.status, required this.rpe, this.warning});
}

class TrainingTip {
  final String title;
  final String message;
  final String? icon;

  const TrainingTip({required this.title, required this.message, this.icon});
}

class TrainingAdvisor {
  static RpeRecommendation recommendRpe(int fatigue) {
    if (fatigue >= 9) {
      return const RpeRecommendation(
        min: 3,
        max: 5,
        zone: IntensityZone.veryLight,
        label:
            'Muy fatigado — hoy no es buen día. Entrena muy ligero o descansa.',
      );
    }
    if (fatigue >= 7) {
      return const RpeRecommendation(
        min: 5,
        max: 6,
        zone: IntensityZone.light,
        label: 'Fatiga alta — baja la intensidad. RPE 5-6, evita fallo.',
      );
    }
    if (fatigue >= 5) {
      return const RpeRecommendation(
        min: 6,
        max: 7,
        zone: IntensityZone.moderate,
        label: 'Fatiga moderada — intensidad media. RPE 6-7, deja 2-3 RIR.',
      );
    }
    if (fatigue >= 3) {
      return const RpeRecommendation(
        min: 7,
        max: 8.5,
        zone: IntensityZone.high,
        label: 'Fatiga leve — buena intensidad. RPE 7-8, deja 1-2 RIR.',
      );
    }
    return const RpeRecommendation(
      min: 8,
      max: 10,
      zone: IntensityZone.maximum,
      label: 'Recuperado — máxima intensidad. RPE 8-10, puedes ir al fallo.',
    );
  }

  static RecoveryStatus recoveryStatus(int fatigue) {
    if (fatigue >= 7) return RecoveryStatus.rest;
    if (fatigue >= 4) return RecoveryStatus.caution;
    return RecoveryStatus.ready;
  }

  static MuscleAdvice advise(
    String muscleGroup,
    int fatigue, {
    double? currentRpe,
  }) {
    final rpe = recommendRpe(fatigue);
    final status = recoveryStatus(fatigue);

    String? warning;
    if (currentRpe != null && fatigue >= 7 && currentRpe >= 8) {
      warning =
          'ALTO: $muscleGroup tiene fatiga $fatigue/10 y estás entrenando a RPE ${currentRpe.toInt()}. '
          'Riesgo de sobreentreno. Se recomienda RPE ${rpe.min}-${rpe.max}.';
    } else if (currentRpe != null && fatigue >= 5 && currentRpe >= 9) {
      warning =
          'PRECAUCIÓN: $muscleGroup tiene fatiga $fatigue/10. '
          'RPE ${currentRpe.toInt()} es muy alto. Recomendado: RPE ${rpe.min}-${rpe.max}.';
    }

    return MuscleAdvice(status: status, rpe: rpe, warning: warning);
  }

  static double recoveryScore(Map<String, int> fatigueValues) {
    if (fatigueValues.isEmpty) return 100;
    final avg =
        fatigueValues.values.fold(0, (a, b) => a + b) / fatigueValues.length;
    return ((1 - (avg - 1) / 9) * 100).clamp(0, 100);
  }

  static ({List<String> ready, List<String> caution, List<String> rest})
  categorizeMuscles(Map<String, int> fatigueValues) {
    final ready = <String>[];
    final caution = <String>[];
    final rest = <String>[];
    for (final e in fatigueValues.entries) {
      switch (recoveryStatus(e.value)) {
        case RecoveryStatus.ready:
          ready.add(e.key);
        case RecoveryStatus.caution:
          caution.add(e.key);
        case RecoveryStatus.rest:
          rest.add(e.key);
      }
    }
    return (ready: ready, caution: caution, rest: rest);
  }

  static List<TrainingTip> generateTips({
    required Map<String, int> fatigueValues,
    required List<double> weeklyVolumes,
    required int weeksTraining,
    required double recoveryScore,
  }) {
    final tips = <TrainingTip>[];

    if (fatigueValues.isNotEmpty) {
      final highFatigue = fatigueValues.entries
          .where((e) => e.value >= 7)
          .toList();
      if (highFatigue.isNotEmpty) {
        final names = highFatigue.map((e) => _nombreMusculo(e.key)).join(', ');
        tips.add(
          TrainingTip(
            title: 'Músculos sobrecargados',
            message:
                '$names están muy fatigados. Prioriza descanso o entrena solo con RPE bajo.',
            icon: '⚠️',
          ),
        );
      }
    }

    if (weeklyVolumes.length >= 4) {
      final last4 = weeklyVolumes.sublist(weeklyVolumes.length - 4);
      bool increasing = true;
      for (int i = 1; i < last4.length; i++) {
        if (last4[i] < last4[i - 1] * 0.95) {
          increasing = false;
          break;
        }
      }
      if (increasing && last4.last > last4.first) {
        tips.add(
          TrainingTip(
            title: 'Semana de descarga',
            message:
                'Llevas 4+ semanas aumentando volumen. Considera una semana de descarga (deload) '
                'reduciendo volumen e intensidad al 50-60% para asimilar el progreso.',
            icon: '📉',
          ),
        );
      }
    }

    if (recoveryScore < 40) {
      tips.add(
        TrainingTip(
          title: 'Recuperación general baja',
          message:
              'Tu puntaje de recuperación es ${recoveryScore.toInt()}%. '
              'Prioriza sueño, nutrición y estrés bajo. Reduce intensidad unos días.',
          icon: '🛌',
        ),
      );
    } else if (recoveryScore >= 80) {
      tips.add(
        TrainingTip(
          title: 'Buen momento para entrenar',
          message:
              'Tu recuperación está al ${recoveryScore.toInt()}%. '
              'Es buen momento para darle caña a los músculos que tengas descansados.',
          icon: '💪',
        ),
      );
    }

    return tips;
  }

  static double estimar1RM(double peso, int reps) {
    if (reps <= 1) return peso;
    return peso * (1 + reps / 30);
  }

  static String? progresoEjercicio(
    String ejercicio,
    List<double> pesosHistoricos,
  ) {
    if (pesosHistoricos.length < 3) return null;
    final recientes = pesosHistoricos.sublist(pesosHistoricos.length - 3);
    final tendencia = recientes.last - recientes.first;
    if (tendencia > 0) {
      return '📈 $ejercicio va en aumento (${tendencia.toStringAsFixed(1)} lbs en 3 sesiones). Sigue así.';
    } else if (tendencia < 0) {
      return '📉 $ejercicio ha bajado ${tendencia.abs().toStringAsFixed(1)} lbs. '
          'Revisa técnica, descanso o nutrición.';
    }
    return null;
  }

  static String? checkBalanceWarning(Map<String, double> muscleVolumes) {
    if (muscleVolumes.length < 4) return null;
    final sorted = muscleVolumes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxV = sorted.first.value;
    final minV = sorted.last.value;
    if (maxV > 0 && minV > 0 && maxV / minV > 4) {
      return '⚠️ Desbalance: ${_nombreMusculo(sorted.first.key)} tiene ${(maxV / minV).round()}x más volumen que '
          '${_nombreMusculo(sorted.last.key)}. Considera equilibrar tu rutina.';
    }
    return null;
  }

  static String _nombreMusculo(String key) {
    const map = {
      'pectoral': 'Pectoral',
      'espalda': 'Espalda',
      'trapecios': 'Trapecios',
      'lumbares': 'Lumbares',
      'cuadriceps': 'Cuádriceps',
      'isquiosurales': 'Isquiosurales',
      'gluteo': 'Glúteo',
      'aductores': 'Aductores',
      'abductores': 'Abductores',
      'deltoides_anterior': 'Del. Anterior',
      'deltoides_lateral': 'Del. Lateral',
      'deltoides_posterior': 'Del. Posterior',
      'biceps': 'Bíceps',
      'triceps': 'Tríceps',
      'antebrazos': 'Antebrazos',
      'gemelos': 'Gemelos',
      'abdominales': 'Abdominales',
      'cuello': 'Cuello',
      'Pectoral': 'Pectoral',
      'Espalda': 'Espalda',
      'Trapecios': 'Trapecios',
      'Lumbares': 'Lumbares',
      'Cuadriceps': 'Cuádriceps',
      'Isquiosurales': 'Isquiosurales',
      'Gluteo': 'Glúteo',
      'Glúteo': 'Glúteo',
      'Aductores': 'Aductores',
      'Abductores': 'Abductores',
      'Deltoides Anterior': 'Del. Anterior',
      'Deltoides Lateral': 'Del. Lateral',
      'Deltoides Posterior': 'Del. Posterior',
      'Biceps': 'Bíceps',
      'Bíceps': 'Bíceps',
      'Triceps': 'Tríceps',
      'Tríceps': 'Tríceps',
      'Antebrazos': 'Antebrazos',
      'Gemelos': 'Gemelos',
      'Abdominales': 'Abdominales',
      'Cuello': 'Cuello',
    };
    return map[key] ?? key;
  }
}
