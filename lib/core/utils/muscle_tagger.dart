class MuscleTagger {
  MuscleTagger._();

  static const Map<String, List<String>> _diccionario = {
    'Deltoides Posterior': [
      'deltoides posterior',
      'posterior deltoide',
      'pajaro',
      'face pull',
      'rear delt',
      'reverse fly',
    ],
    'Deltoides Lateral': [
      'deltoides lateral',
      'lateral deltoide',
      'elevacion lateral',
      'lateral raise',
    ],
    'Deltoides Anterior': [
      'deltoides anterior',
      'anterior deltoide',
      'hombro',
      'deltoide',
      'press militar',
      'elevacion frontal',
      'front raise',
    ],
    'Antebrazos': [
      'antebrazo',
      'muneca',
      'wrist',
      'forearm',
      'curl de antebrazo',
      'curl de muneca',
      'agarre',
    ],
    'Abdominales': [
      'abdominal',
      'abs',
      'crunch',
      'sit up',
      'plancha',
      'plank',
      'elevacion de pierna',
      'leg raise',
      'corte',
      'woodchop',
      'cable crunch',
    ],
    'Aductores': ['aductor', 'adductor', 'aduptor', 'aduccion'],
    'Abductores': ['abductor', 'abduccion', 'abduction'],
    'Cuello': ['cuello', 'neck', 'extension de cuello'],
    'Trapecios': ['trapecio', 'shrug', 'encogimiento', 'trap'],
    'Espalda': [
      'espalda',
      'remo',
      'dominada',
      'jalon',
      'pull over',
      'pullover',
      'dorsal',
      'polea al pecho',
    ],
    'Isquiosurales': [
      'femoral',
      'isquio',
      'peso muerto',
      'curl femoral',
      'buenos dias',
      'leg curl',
    ],
    'Gluteo': [
      'gluteo',
      'hip thrust',
      'hip trust',
      'hip trus',
      'hiptrus',
      'huptrus',
      'patada de gluteo',
      'puente',
    ],
    'Cuadriceps': [
      'pierna',
      'cuadricep',
      'sentadilla',
      'prensa',
      'zancada',
      'extension de pierna',
      'leg extension',
      'sissy',
      'bulgara',
      'bulgaro',
      'haka',
    ],
    'Gemelos': ['gemelo', 'pantorrilla', 'pantorilla', 'calf'],
    'Pectoral': [
      'pech',
      'press banca',
      'apertura',
      'press plano',
      'prss plano',
      'press inclinado',
      'fondos en paralela',
    ],
    'Triceps': [
      'tricep',
      'tricpes',
      'frances',
      'jalon de tricep',
      'patada de tricep',
      'copa',
    ],
    'Biceps': ['biceps', 'bicep', 'predicador', 'martillo', 'curl'],
    'Lumbares': ['lumbar', 'hiperextension', 'extension de espalda baja'],
  };

  static final List<MapEntry<String, List<String>>> _gruposOrdenados =
      _diccionario.entries.toList();

  static String clasificar(String ejercicio) {
    final normalizado = _normalizar(ejercicio.toLowerCase());

    for (final entry in _gruposOrdenados) {
      for (final keyword in entry.value) {
        final kwNormalizado = _normalizar(keyword.toLowerCase());
        if (normalizado.contains(kwNormalizado)) {
          return entry.key;
        }
      }
    }

    return 'Sin clasificar';
  }

  static String _normalizar(String texto) {
    const conAcentos = 'áéíóúüñàèìòùäëïöü';
    const sinAcentos = 'aeiouunaeiouaeiou';
    final buffer = StringBuffer();
    for (final char in texto.runes) {
      final c = String.fromCharCode(char);
      final idx = conAcentos.indexOf(c);
      if (idx >= 0) {
        buffer.write(sinAcentos[idx]);
      } else {
        buffer.write(c);
      }
    }
    return buffer.toString();
  }
}
