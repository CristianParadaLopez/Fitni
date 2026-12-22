class StressIndexCalculator {
  static double porSerie({double? rpe, int? rir}) {
    if (rpe != null) {
      return 0.2 * rpe - 0.8;
    }
    if (rir != null) {
      final rpeEstimado = 10 - rir;
      return 0.2 * rpeEstimado - 0.8;
    }
    return 0;
  }

  static double cargaSemanal({
    required List<Map<String, dynamic>> series,
    required String grupoMuscular,
    required DateTime fecha,
  }) {
    final weekAgo = fecha.subtract(const Duration(days: 7));
    final endOfDay = DateTime(fecha.year, fecha.month, fecha.day, 23, 59, 59);

    double suma = 0;
    for (final s in series) {
      if (s['grupoMuscular'] != grupoMuscular) continue;
      final serieFecha = s['fecha'] as DateTime;
      if (serieFecha.isAfter(weekAgo) && serieFecha.isBefore(endOfDay)) {
        suma += (s['stressIndex'] as num?)?.toDouble() ?? 0;
      }
    }
    return suma;
  }
}
