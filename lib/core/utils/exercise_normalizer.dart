class ExerciseNormalizer {
  ExerciseNormalizer._();

  static const List<String> _safeAnnotationMarkers = [
    'lesion',
    'dolor',
    'molestia',
    'malestar',
    'esa no',
    'me cuesta',
    'no siento',
    'fatiga',
    'caliente mal',
    'modalidad no especificada',
    'implemento no especificado',
  ];

  static String clean(String value) {
    return value
        .replaceAll(RegExp(r'[🆕🔽⬆️⬅️🔴🟢⭐🔥💪😅❌⚠️✅]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String canonicalName(String raw) {
    final cleaned = clean(raw);
    if (cleaned.isEmpty) return cleaned;

    final key = normalizeKey(cleaned);
    if (_containsAny(key, [
      'apertura inversa',
      'aperturas inversas',
      'aperturas inversisas',
      'apertura inversisas',
    ])) {
      return 'Deltoides posteriores';
    }
    if (_containsAny(key, [
          'curl atras del torzo',
          'curl atras del torso',
          'curl detras del torzo',
          'curl detras del torso',
          'bicep atras del torzo',
          'bicep atras del torso',
          'biceps atras del torzo',
          'biceps atras del torso',
        ]) ||
        (key.contains('biceps') &&
            (key.contains('atras del torso') ||
                key.contains('atras del torzo'))) ||
        (key.contains('curl') &&
            (key.contains('atras del torso') ||
                key.contains('atras del torzo')))) {
      return 'Curl de bíceps inclinado con mancuernas';
    }
    if (key.contains('bulgar')) {
      return key.contains('smith')
          ? 'Sentadilla búlgara en máquina Smith'
          : 'Sentadilla búlgara con mancuernas';
    }
    if (_containsAny(key, [
          'press frances',
          'triceps frances',
          'triceps copa',
          'tricep copa',
          'triceps mancuerna',
          'tricep mancuerna',
          'extension de triceps',
          'rompecraneos',
          'rompe craneos',
        ]) ||
        ((key.contains('tricep') || key.contains('triceps')) &&
            (key.contains('copa') ||
                key.contains('mancuern') ||
                key.contains('frances') ||
                key.contains('rompecraneos') ||
                key.contains('rompe craneos')))) {
      return 'Press francés';
    }
    if (_containsAny(key, [
      'curl predicador',
      'curl de predicador',
      'predicador',
    ])) {
      return key.contains('barra')
          ? 'Curl predicador con barra'
          : 'Curl predicador en máquina';
    }
    if (_containsAny(key, [
      'apertura inversa',
      'aperturas inversas',
      'reverse fly',
      'deltoides posterior',
      'deltoide posterior',
    ])) {
      return 'Deltoides posteriores';
    }
    if (_containsAny(key, [
      'apertura',
      'aperturas',
      'apertura de pecho',
      'apertura pecho',
      'peck deck',
      'pec deck',
      'crossover de pecho',
      'cruce de poleas',
    ])) {
      return 'Apertura de pecho';
    }
    if (_containsAny(key, [
      'curl inverso',
      'curl invertido',
      'antebrazo inverso',
      'antebrazo invertido',
      'antebrazos barra',
      'antebrazo barra',
    ])) {
      return 'Antebrazo con barra';
    }
    if (key.contains('antebrazo')) {
      return 'Antebrazo';
    }
    if (_containsAny(key, ['abdominal', 'abs'])) {
      return 'Abdominales';
    }
    if (_containsAny(key, ['aductor', 'aduptor', 'aducptor', 'aduccion'])) {
      return 'Aductores';
    }
    if (_containsAny(key, [
      'pantorrilla',
      'pantorilla',
      'pantorrillas',
      'gemelo',
      'gemelos',
    ])) {
      return 'Pantorrillas';
    }

    final base = _baseName(cleaned);
    return base.isEmpty ? cleaned : base;
  }

  static String canonicalMuscleGroup(String raw, String fallback) {
    final name = canonicalName(raw);
    final key = normalizeKey(name);
    if (key == 'abdominales') return 'Abdominales';
    if (key == 'aductores') return 'Aductores';
    if (key.startsWith('antebrazo')) return 'Antebrazos';
    if (key == 'apertura de pecho') return 'Pectoral';
    if (key == 'deltoides posteriores') return 'Deltoides Posterior';
    if (key.startsWith('curl de biceps')) return 'Biceps';
    if (key.startsWith('sentadilla bulgara')) return 'Gluteo';
    if (key == 'press frances') return 'Triceps';
    if (key.startsWith('curl predicador')) return 'Biceps';
    if (key == 'pantorrillas') return 'Gemelos';
    return fallback;
  }

  static String keyFor(String raw) => normalizeKey(canonicalName(raw));

  static bool isSafeAnnotation(String annotation) {
    final key = normalizeKey(annotation);
    return _safeAnnotationMarkers.any(key.contains);
  }

  static String? annotationFor(String raw) {
    final cleaned = clean(raw);
    final annotation = _parentheticalAnnotation(cleaned);
    if (annotation == null || !isSafeAnnotation(annotation)) return null;
    return annotation;
  }

  static String _baseName(String value) {
    final start = value.indexOf('(');
    if (start == -1) return value;
    return value.substring(0, start).trim();
  }

  static String sourceName(String original, String fallback) {
    final cleaned = clean(original);
    return cleaned.isEmpty ? clean(fallback) : cleaned;
  }

  static bool isLikelyExerciseName(String raw) {
    final value = clean(raw);
    if (value.length < 3 || value.length > 80) return false;
    if (!RegExp(r'[a-zA-ZáéíóúüñÁÉÍÓÚÜÑ]').hasMatch(value)) return false;
    if (RegExp(r'^[\s(\[.\-—]*\d').hasMatch(value)) return false;
    if (RegExp(r'^\s*[@(\[]').hasMatch(value)) return false;
    if (RegExp(
      r'\d+\s*(lbs?|r\b|rep\b|reps\b|serie\b|series\b|seg\b|segundos?\b|min\b|minutos?\b|placas?\b)',
      caseSensitive: false,
    ).hasMatch(value)) {
      return false;
    }
    return true;
  }

  static bool _containsAny(String value, List<String> candidates) {
    return candidates.any(value.contains);
  }

  static String normalizeKey(String value) {
    final lower = clean(value).toLowerCase();
    const accented = 'áéíóúüñàèìòùäëïöü';
    const plain = 'aeiouunaeiouaeiou';
    final buffer = StringBuffer();

    for (final rune in lower.runes) {
      final character = String.fromCharCode(rune);
      final index = accented.indexOf(character);
      buffer.write(index == -1 ? character : plain[index]);
    }

    return buffer
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static String? _parentheticalAnnotation(String value) {
    final start = value.indexOf('(');
    if (start == -1 || !value.endsWith(')')) return null;
    return value.substring(start + 1, value.length - 1).trim();
  }
}
