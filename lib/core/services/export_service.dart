import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExportService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> exportToXlsx(String uid) async {
    final excel = Excel.createExcel();

    await _addDailyLogsSheet(excel, uid);
    await _addFatigueLogsSheet(excel, uid);
    await _addWorkoutSetsSheet(excel, uid);

    final fileBytes = excel.save();
    if (fileBytes == null) throw Exception('Error al generar el archivo');

    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/looksmuxcle_export.xlsx';
    await File(path).writeAsBytes(fileBytes);

    await Share.shareXFiles([XFile(path)], text: 'LooksMuscle - Exportación');
  }

  Future<void> _addDailyLogsSheet(Excel excel, String uid) async {
    final sheet = excel['DailyLogs'];
    sheet.appendRow(
      _header([
        'Fecha',
        'Peso (lbs)',
        'Horas Sueño',
        'Calidad Sueño',
        'Estrés',
        'Pasos',
        'Motivación',
        'Hambre',
        'Proteína (g)',
        'Carbos (g)',
        'Grasa (g)',
        'Calorías',
        'Comida Pre',
        'Comida Post',
      ]),
    );

    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('dailyLogs')
        .orderBy('fecha', descending: true)
        .get();

    for (final doc in snap.docs) {
      final d = doc.data();
      sheet.appendRow([
        TextCellValue(_fechaStr(d['fecha'])),
        _num(d['pesoCorporalLbs']),
        _num(d['horasSueno']),
        _int(d['calidadSueno']),
        _int(d['estresGeneral']),
        _int(d['pasosDiarios']),
        _int(d['motivacion']),
        _int(d['hambreSaciedad']),
        _num(d['proteinaG']),
        _num(d['carbosG']),
        _num(d['grasaG']),
        _num(d['caloriasTotales']),
        TextCellValue(d['horaComidaPre'] ?? ''),
        TextCellValue(d['horaComidaPost'] ?? ''),
      ]);
    }
  }

  Future<void> _addFatigueLogsSheet(Excel excel, String uid) async {
    final sheet = excel['Fatiga'];
    sheet.appendRow(
      _header([
        'Fecha',
        'Pectoral',
        'Espalda',
        'Cuádriceps',
        'Isquiosurales',
        'Glúteo',
        'Deltoides',
        'Bíceps',
        'Tríceps',
        'Gemelos',
        'Lumbares',
      ]),
    );

    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('fatigueLogs')
        .orderBy('fecha', descending: true)
        .get();

    for (final doc in snap.docs) {
      final d = doc.data();
      sheet.appendRow([
        TextCellValue(_fechaStr(d['fecha'])),
        _int(d['pectoral']),
        _int(d['espalda']),
        _int(d['cuadriceps']),
        _int(d['isquiosurales']),
        _int(d['gluteo']),
        _int(d['deltoides']),
        _int(d['biceps']),
        _int(d['triceps']),
        _int(d['gemelos']),
        _int(d['lumbares']),
      ]);
    }
  }

  Future<void> _addWorkoutSetsSheet(Excel excel, String uid) async {
    final sheet = excel['Series'];
    sheet.appendRow(
      _header([
        'Fecha',
        'Rutina',
        'Ejercicio',
        'Ejercicio canónico',
        'Ejercicio original',
        'Grupo Muscular',
        'Tipo Serie',
        'Peso (lbs)',
        'Reps',
        'RIR',
        'RPE',
        'Stress Index',
        'Descanso (min)',
        'Ajuste/Dolor',
      ]),
    );

    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('workoutSets')
        .orderBy('fecha', descending: true)
        .get();

    for (final doc in snap.docs) {
      final d = doc.data();
      sheet.appendRow([
        TextCellValue(_fechaStr(d['fecha'])),
        TextCellValue(d['rutina'] ?? ''),
        TextCellValue(d['ejercicio'] ?? ''),
        TextCellValue(d['ejercicioCanonico'] ?? ''),
        TextCellValue(d['ejercicioOriginal'] ?? ''),
        TextCellValue(d['grupoMuscular'] ?? ''),
        TextCellValue(d['tipoSerie'] ?? ''),
        _num(d['pesoLbs']),
        _int(d['reps']),
        _int(d['rir']),
        _num(d['rpe']),
        _num(d['stressIndex']),
        _num(d['descansoMin']),
        TextCellValue(d['ajusteTecnicoDolor'] ?? ''),
      ]);
    }
  }

  List<CellValue?> _header(List<String> titles) =>
      titles.map((t) => TextCellValue(t) as CellValue?).toList();

  CellValue? _int(dynamic v) {
    if (v == null) return null;
    return IntCellValue((v as num).toInt());
  }

  CellValue? _num(dynamic v) {
    if (v == null) return null;
    return DoubleCellValue((v as num).toDouble());
  }

  String _fechaStr(dynamic ts) {
    if (ts is Timestamp) {
      final dt = ts.toDate();
      return '${dt.year}-${_p(dt.month)}-${_p(dt.day)} ${_p(dt.hour)}:${_p(dt.minute)}';
    }
    return '';
  }

  String _p(int n) => n.toString().padLeft(2, '0');
}
