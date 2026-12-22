import 'package:cloud_firestore/cloud_firestore.dart';

/// Una observación fechada. No representa ni rellena días sin medición.
class BodyWeight {
  final String id;
  final DateTime fecha;
  final String day;
  final double pesoCorporalLbs;
  final String collection;
  final Map<String, dynamic> _source;

  BodyWeight._(
    this.id,
    this.fecha,
    this.day,
    this.pesoCorporalLbs,
    this.collection,
    Map<String, dynamic> source,
  ) : _source = Map.unmodifiable(source);

  factory BodyWeight.manual({
    required String id,
    required DateTime day,
    required double pounds,
  }) {
    return BodyWeight.fromMap({
      'schemaVersion': 1,
      'fecha': Timestamp.fromDate(
        DateTime.utc(day.year, day.month, day.day, 6),
      ),
      'fechaDia': _day(day),
      'pesoCorporalLbs': pounds,
      'unit': 'lb',
      'sourceKind': 'manual',
      'dateSource': 'manual_date',
      'datePrecision': 'day',
      'timezone': 'America/El_Salvador',
      'registeredAt': Timestamp.now(),
    }, id);
  }

  factory BodyWeight.fromMap(
    Map<String, dynamic> map,
    String id, {
    String collection = 'bodyWeights',
  }) {
    final stamp = map['fecha'], value = map['pesoCorporalLbs'];
    if (id.isEmpty ||
        stamp is! Timestamp ||
        value is! num ||
        !value.isFinite ||
        value <= 0 ||
        value > 1500 ||
        (map['unit'] != null && map['unit'] != 'lb')) {
      throw const FormatException(
        'La medición necesita fecha y peso válido en libras.',
      );
    }
    final fecha = stamp.toDate();
    final day = map['fechaDia'] as String? ?? _day(fecha);
    final parsed = DateTime.tryParse(day);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day) ||
        parsed == null ||
        _day(parsed) != day) {
      throw const FormatException('La fecha civil del peso es inválida.');
    }
    return BodyWeight._(
      id,
      fecha,
      day,
      value.toDouble(),
      collection,
      collection == 'dailyLogs'
          ? {'sourceKind': 'legacy_daily_log', 'sourcePath': 'dailyLogs/$id'}
          : map,
    );
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String get formattedPounds => pesoCorporalLbs.toStringAsFixed(2);
  String get formattedDate =>
      '${day.substring(8)}/${day.substring(5, 7)}/${day.substring(0, 4)}';
  String? get sourceOriginalText => _source['sourceOriginalText'] as String?;
  DateTime get registeredAt => _source['registeredAt'] is Timestamp
      ? (_source['registeredAt'] as Timestamp).toDate()
      : fecha;
  Map<String, dynamic> toMap() => {
    ..._source,
    'schemaVersion': 1,
    'fecha': Timestamp.fromDate(fecha),
    'fechaDia': day,
    'pesoCorporalLbs': pesoCorporalLbs,
    'unit': 'lb',
  };
}

List<BodyWeight> mergeBodyWeights(
  List<BodyWeight> body,
  List<BodyWeight> legacy,
) {
  final keys = body.map((w) => '${w.day}|${w.pesoCorporalLbs}').toSet();
  final result = [
    ...body,
    ...legacy.where((w) => !keys.contains('${w.day}|${w.pesoCorporalLbs}')),
  ];
  result.sort((a, b) {
    final day = a.day.compareTo(b.day);
    return day != 0 ? day : a.registeredAt.compareTo(b.registeredAt);
  });
  return result;
}
