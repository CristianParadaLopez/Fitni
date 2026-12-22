/// Puentes explícitos de variante; nunca deduce Smith, agarre o profundidad.
const exerciseRecordIds = <String, String>{
  'Lying_Triceps_Press': 'french_press_barbell',
  'Hammer_Curls': 'hammer_curl',
};
String exerciseRecordId(String visualId) =>
    exerciseRecordIds[visualId] ?? visualId;
