import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/fatigue_log.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/muscle_body_view.dart';
import '../../shared/widgets/slider_1_10.dart';
import 'fatigue_providers.dart';

class FatigueScreen extends ConsumerWidget {
  const FatigueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLog = ref.watch(todayFatigueLogProvider);
    return asyncLog.when(
      data: (log) => _FatigueForm(log ?? _defaultLog()),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  FatigueLog _defaultLog() => FatigueLog(
    fecha: DateTime.now(),
    pectoral: 3,
    espalda: 3,
    trapecios: 3,
    cuadriceps: 3,
    isquiosurales: 3,
    gluteo: 3,
    aductores: 3,
    abductores: 3,
    deltoidesAnterior: 3,
    deltoidesLateral: 3,
    deltoidesPosterior: 3,
    biceps: 3,
    triceps: 3,
    antebrazos: 3,
    gemelos: 3,
    abdominales: 3,
    cuello: 3,
    lumbares: 3,
  );
}

class _FatigueForm extends ConsumerStatefulWidget {
  final FatigueLog log;
  const _FatigueForm(this.log);

  @override
  ConsumerState<_FatigueForm> createState() => _FatigueFormState();
}

class _FatigueFormState extends ConsumerState<_FatigueForm> {
  Timer? _saveTimer;
  late Map<String, int> _valores;

  static const _grupos = [
    'pectoral',
    'espalda',
    'trapecios',
    'cuadriceps',
    'isquiosurales',
    'gluteo',
    'aductores',
    'abductores',
    'deltoides_anterior',
    'deltoides_lateral',
    'deltoides_posterior',
    'biceps',
    'triceps',
    'antebrazos',
    'gemelos',
    'abdominales',
    'cuello',
    'lumbares',
  ];

  static const _sinAtlas = ['abductores', 'lumbares'];

  @override
  void initState() {
    super.initState();
    _initFromLog(widget.log);
  }

  @override
  void didUpdateWidget(_FatigueForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.log.fecha != widget.log.fecha) {
      _initFromLog(widget.log);
    }
  }

  void _initFromLog(FatigueLog log) {
    _valores = {
      'pectoral': log.pectoral,
      'espalda': log.espalda,
      'trapecios': log.trapecios,
      'cuadriceps': log.cuadriceps,
      'isquiosurales': log.isquiosurales,
      'gluteo': log.gluteo,
      'aductores': log.aductores,
      'abductores': log.abductores,
      'deltoides_anterior': log.deltoidesAnterior,
      'deltoides_lateral': log.deltoidesLateral,
      'deltoides_posterior': log.deltoidesPosterior,
      'biceps': log.biceps,
      'triceps': log.triceps,
      'antebrazos': log.antebrazos,
      'gemelos': log.gemelos,
      'abdominales': log.abdominales,
      'cuello': log.cuello,
      'lumbares': log.lumbares,
    };
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  FatigueLog _buildLog() => FatigueLog(
    fecha: DateTime.now(),
    pectoral: _valores['pectoral']!,
    espalda: _valores['espalda']!,
    trapecios: _valores['trapecios']!,
    cuadriceps: _valores['cuadriceps']!,
    isquiosurales: _valores['isquiosurales']!,
    gluteo: _valores['gluteo']!,
    aductores: _valores['aductores']!,
    abductores: _valores['abductores']!,
    deltoidesAnterior: _valores['deltoides_anterior']!,
    deltoidesLateral: _valores['deltoides_lateral']!,
    deltoidesPosterior: _valores['deltoides_posterior']!,
    biceps: _valores['biceps']!,
    triceps: _valores['triceps']!,
    antebrazos: _valores['antebrazos']!,
    gemelos: _valores['gemelos']!,
    abdominales: _valores['abdominales']!,
    cuello: _valores['cuello']!,
    lumbares: _valores['lumbares']!,
  );

  void _save() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) ref.read(saveFatigueLogProvider)(_buildLog());
    });
  }

  String _nombreGrupo(String grupo) {
    const nombres = {
      'pectoral': 'Pectoral',
      'espalda': 'Espalda',
      'trapecios': 'Trapecios',
      'cuadriceps': 'Cuadriceps',
      'isquiosurales': 'Isquiosurales',
      'gluteo': 'Glúteo',
      'aductores': 'Aductores',
      'abductores': 'Abductores',
      'deltoides_anterior': 'Deltoides Anterior',
      'deltoides_lateral': 'Deltoides Lateral',
      'deltoides_posterior': 'Deltoides Posterior',
      'biceps': 'Bíceps',
      'triceps': 'Tríceps',
      'antebrazos': 'Antebrazos',
      'gemelos': 'Gemelos',
      'abdominales': 'Abdominales',
      'cuello': 'Cuello',
      'lumbares': 'Lumbares',
    };
    return nombres[grupo] ?? grupo[0].toUpperCase() + grupo.substring(1);
  }

  void _openMuscleSheet(BuildContext context, String grupo) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Slider1To10(
                label: _nombreGrupo(grupo),
                value: _valores[grupo]!,
                stoplight: StoplightMode.highIsBad,
                onChanged: (v) {
                  setState(() => _valores[grupo] = v);
                  setSheetState(() {});
                },
                onChangeEnd: (_) => _save(),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fatiga muscular')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '¿Qué tan fatigado está cada grupo hoy?',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          MuscleBodyView(
            valores: _valores,
            colorFor: (num v) => stoplightColorHighIsBad(v),
            onMuscleTap: (grupo) => _openMuscleSheet(context, grupo),
          ),
          const SizedBox(height: 8),
          for (final grupo in _sinAtlas) ...[
            _GrupoSinAtlasCard(
              grupo: grupo,
              nombre: _nombreGrupo(grupo),
              value: _valores[grupo]!,
              onTap: () => _openMuscleSheet(context, grupo),
            ),
            const SizedBox(height: 8),
          ],
          ExpansionTile(
            title: const Text('Ver todos los valores'),
            initiallyExpanded: false,
            children: [
              for (final grupo in _grupos) ...[
                Slider1To10(
                  label: _nombreGrupo(grupo),
                  value: _valores[grupo]!,
                  stoplight: StoplightMode.highIsBad,
                  onChanged: (v) => setState(() => _valores[grupo] = v),
                  onChangeEnd: (_) => _save(),
                ),
                const SizedBox(height: 4),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _GrupoSinAtlasCard extends StatelessWidget {
  final String grupo;
  final String nombre;
  final int value;
  final VoidCallback onTap;

  const _GrupoSinAtlasCard({
    required this.grupo,
    required this.nombre,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = stoplightColorHighIsBad(value);
    return Card(
      color: color.withValues(alpha: 0.2),
      child: ListTile(
        leading: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        title: Text(nombre, style: Theme.of(context).textTheme.titleSmall),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color != AppColors.amarillo ? Colors.white : Colors.black,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
