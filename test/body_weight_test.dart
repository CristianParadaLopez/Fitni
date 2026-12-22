import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/models/body_weight.dart';
import 'package:looksmuxcle/core/services/body_weight_repository.dart';
import 'package:looksmuxcle/core/models/daily_log.dart';
import 'routine_flow_test.dart' show MemoryFirestore;

void main() {
  test('medición manual conserva fecha civil, no crea valores diarios', () {
    final weight = BodyWeight.manual(
      id: 'w',
      day: DateTime(2026, 11, 18),
      pounds: 135,
    );
    final map = weight.toMap();
    expect(
      (map['fecha'] as Timestamp).toDate().toUtc(),
      DateTime.utc(2026, 11, 18, 6),
    );
    expect(map['fechaDia'], '2026-11-18');
    expect(map['pesoCorporalLbs'], 135);
    expect(map.containsKey('horasSueno'), false);
    expect(map.containsKey('proteinaG'), false);
    expect(BodyWeight.fromMap(map, 'w').pesoCorporalLbs, 135);
    for (final value in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
        () => BodyWeight.manual(id: 'w', day: DateTime(2026), pounds: value),
        throwsFormatException,
      );
    }
  });

  test(
    'fusión conserva mediciones iguales en otros días y no rellena huecos',
    () {
      final first = BodyWeight.manual(
        id: 'one',
        day: DateTime(2026, 11, 10),
        pounds: 137,
      );
      final second = BodyWeight.manual(
        id: 'two',
        day: DateTime(2026, 11, 18),
        pounds: 137,
      );
      final legacy = BodyWeight.fromMap(
        first.toMap(),
        'legacy',
        collection: 'dailyLogs',
      );
      final result = mergeBodyWeights([first, second], [legacy]);
      expect(result.length, 2);
      expect(result.map((w) => w.day), ['2026-11-10', '2026-11-18']);
      expect(result.map((w) => w.pesoCorporalLbs), [137, 137]);
      expect(result.first.id, 'one');
    },
  );

  test('peso histórico mantiene fuente, decimales y procedencia de fecha', () {
    final weight = BodyWeight.fromMap({
      'fecha': Timestamp.fromDate(DateTime.utc(2026, 8, 9, 6)),
      'fechaDia': '2026-08-09',
      'pesoCorporalLbs': 134.70,
      'unit': 'lb',
      'sourceKind': 'historical_note',
      'sourceOriginalText': 'Peso corporal 134.70',
      'sourcePath': 'trainingSources/fuente',
      'dateSource': 'title',
    }, 'hist');
    expect(weight.toMap()['sourceOriginalText'], 'Peso corporal 134.70');
    expect(weight.day, '2026-08-09');
    expect(weight.formattedPounds, '134.70');
    expect(
      () => BodyWeight.fromMap({
        'fecha': Timestamp.now(),
        'pesoCorporalLbs': 0,
      }, 'bad'),
      throwsFormatException,
    );
    expect(
      () => BodyWeight.fromMap({
        'fecha': Timestamp.now(),
        'pesoCorporalLbs': 130,
        'fechaDia': '2026-02-31',
      }, 'bad'),
      throwsFormatException,
    );
  });

  test('varias mediciones del mismo día conservan el orden de registro', () {
    final first = BodyWeight.fromMap({
      ...BodyWeight.manual(
        id: 'a',
        day: DateTime(2026, 11, 18),
        pounds: 135,
      ).toMap(),
      'registeredAt': Timestamp.fromDate(DateTime.utc(2026, 11, 18, 10)),
    }, 'a');
    final second = BodyWeight.fromMap({
      ...BodyWeight.manual(
        id: 'b',
        day: DateTime(2026, 11, 18),
        pounds: 136,
      ).toMap(),
      'registeredAt': Timestamp.fromDate(DateTime.utc(2026, 11, 18, 18)),
    }, 'b');
    expect(mergeBodyWeights([second, first], []).last.id, 'b');
    expect(
      BodyWeight.manual(
        id: 'm',
        day: DateTime(2026),
        pounds: 135,
      ).toMap()['registeredAt'],
      isA<Timestamp>(),
    );
  });

  test('guardar seguimiento diario no serializa peso corporal', () {
    final log = DailyLog(
      fecha: DateTime(2026, 12, 21),
      pesoCorporalLbs: 130,
      horasSueno: 7,
      calidadSueno: 4,
      estresGeneral: 3,
      pasosDiarios: 8000,
      motivacion: 8,
      hambreSaciedad: 5,
      proteinaG: 0,
      carbosG: 0,
      grasaG: 0,
    );
    final savedFields = log.toMap();
    expect(savedFields.containsKey('pesoCorporalLbs'), isFalse);
    expect(savedFields['horasSueno'], 7);
    expect(savedFields['estresGeneral'], 3);
    expect(savedFields['motivacion'], 8);
  });

  test(
    'crear es idempotente, rechaza conflicto y nunca modifica dailyLogs',
    () async {
      final db = MemoryFirestore();
      db.data['users/u/dailyLogs/2026-11-18'] = {'preservar': true};
      final repository = FirestoreBodyWeightRepository(firestore: db);
      final weight = BodyWeight.manual(
        id: 'one',
        day: DateTime(2026, 11, 18),
        pounds: 135,
      );
      await repository.create('u', weight);
      await repository.create('u', weight);
      expect(db.data.length, 2);
      expect(db.data['users/u/dailyLogs/2026-11-18'], {'preservar': true});
      await expectLater(
        repository.create(
          'u',
          BodyWeight.manual(
            id: 'one',
            day: DateTime(2026, 11, 18),
            pounds: 140,
          ),
        ),
        throwsStateError,
      );
      expect(db.data['users/u/bodyWeights/one']!['pesoCorporalLbs'], 135);
      expect(db.readPaths.toSet(), {'users/u/bodyWeights/one'});
    },
  );
}
