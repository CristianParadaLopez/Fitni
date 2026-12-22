import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/workout_set.dart';
import '../../core/utils/muscle_tagger.dart';
import '../../core/utils/exercise_normalizer.dart';
import '../../core/utils/training_advisor.dart';
import '../../shared/widgets/stepper_input.dart';
import '../../shared/widgets/rpe_selector.dart';
import '../fatigue/fatigue_providers.dart';
import 'workout_providers.dart';
import 'exercise_library_screen.dart';
import '../../core/models/exercise_definition.dart';
import '../../core/models/training_record_context.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  final _rutinaController = TextEditingController();
  final _ejercicioController = TextEditingController();
  final _ejercicioFocusNode = FocusNode();
  final _ajusteController = TextEditingController();
  TipoSerie _tipoSerie = TipoSerie.efectiva;
  String _ejercicio = '';
  ExerciseDefinition? _selectedDefinition;
  double _pesoLbs = 0;
  int _reps = 0;
  double? _rpe;
  int? _rir;
  double _descansoMin = 90;
  String _grupoMuscular = '';
  String? _ajusteTecnicoDolor;

  @override
  void dispose() {
    _rutinaController.dispose();
    _ejercicioController.dispose();
    _ejercicioFocusNode.dispose();
    _ajusteController.dispose();
    super.dispose();
  }

  Future<void> _elegirEjercicio() async {
    final exercise = await Navigator.of(context).push<ExerciseDefinition>(
      MaterialPageRoute(
        builder: (_) => const ExerciseLibraryScreen(seleccionar: true),
      ),
    );
    if (exercise == null || !mounted) return;
    setState(() {
      _selectedDefinition = exercise;
      _ejercicio = exercise.nombre;
      _ejercicioController.text = exercise.nombre;
      _grupoMuscular = exercise.grupoMuscularRegistro;
    });
  }

  void _clasificarEjercicio() {
    final nombre = _ejercicio.trim();
    if (nombre.isEmpty) return;
    setState(() {
      _grupoMuscular = MuscleTagger.clasificar(nombre);
    });
  }

  Future<void> _guardar() async {
    if (_ejercicio.trim().isEmpty) return;
    if (_rpe == null && _rir == null) return;

    final catalog = ref.read(exerciseCatalogProvider).asData?.value ?? [];
    final exact = catalog
        .where((entry) => entry.nombre == _ejercicio.trim())
        .toList();
    final definitionId = exact.length == 1
        ? exact.single.exerciseDefinitionId ?? _selectedDefinition?.recordId
        : _selectedDefinition?.recordId;
    final visibleName = exact.length == 1
        ? exact.single.nombre
        : _selectedDefinition?.nombre ??
              ExerciseNormalizer.canonicalName(_ejercicio);
    final set = WorkoutSet.create(
      context: TrainingRecordContext.fromMap({
        'exerciseDefinitionId': ?definitionId,
        'visualDefinitionId': ?_selectedDefinition?.id,
        'comparisonVerified': false,
      }),
      fecha: DateTime.now(),
      rutina: _rutinaController.text.trim().isEmpty
          ? 'General'
          : _rutinaController.text.trim(),
      ejercicio: _ejercicio.trim(),
      ejercicioCanonico: visibleName,
      ejercicioOriginal: _ejercicio.trim(),
      grupoMuscular: ExerciseNormalizer.canonicalMuscleGroup(
        _ejercicio,
        _grupoMuscular,
      ),
      tipoSerie: _tipoSerie,
      pesoLbs: _pesoLbs > 0 ? _pesoLbs : null,
      reps: _reps > 0 ? _reps : null,
      rpe: _rpe,
      rir: _rir,
      descansoMin: _descansoMin,
      ajusteTecnicoDolor: _ajusteTecnicoDolor,
    );

    try {
      await ref.read(saveWorkoutSetProvider)(set);
      _resetForm();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Serie guardada')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _resetForm() {
    _ejercicioController.clear();
    _ajusteController.clear();
    setState(() {
      _ejercicio = '';
      _selectedDefinition = null;
      _pesoLbs = 0;
      _reps = 0;
      _rpe = null;
      _rir = null;
      _descansoMin = 90;
      _ajusteTecnicoDolor = null;
      _grupoMuscular = '';
    });
  }

  int? _fatigaDelMusculo(String? grupo, Map<String, int>? fatigueMap) {
    if (grupo == null || grupo.isEmpty || fatigueMap == null) return null;
    if (grupo == 'Sin clasificar') return null;
    final key = _normalizarKey(grupo);
    return fatigueMap[key];
  }

  String _normalizarKey(String grupo) {
    return grupo
        .toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('í', 'i');
  }

  @override
  Widget build(BuildContext context) {
    final exercises = ref.watch(allExercisesProvider);
    final todayFatigue = ref.watch(todayFatigueLogProvider).asData?.value;
    final fatigueMap = todayFatigue != null
        ? {
            'pectoral': todayFatigue.pectoral,
            'espalda': todayFatigue.espalda,
            'trapecios': todayFatigue.trapecios,
            'cuadriceps': todayFatigue.cuadriceps,
            'isquiosurales': todayFatigue.isquiosurales,
            'gluteo': todayFatigue.gluteo,
            'aductores': todayFatigue.aductores,
            'abductores': todayFatigue.abductores,
            'deltoides_anterior': todayFatigue.deltoidesAnterior,
            'deltoides_lateral': todayFatigue.deltoidesLateral,
            'deltoides_posterior': todayFatigue.deltoidesPosterior,
            'biceps': todayFatigue.biceps,
            'triceps': todayFatigue.triceps,
            'antebrazos': todayFatigue.antebrazos,
            'gemelos': todayFatigue.gemelos,
            'abdominales': todayFatigue.abdominales,
            'cuello': todayFatigue.cuello,
            'lumbares': todayFatigue.lumbares,
          }
        : null;

    final fatiga = _fatigaDelMusculo(_grupoMuscular, fatigueMap);
    final advice = fatiga != null
        ? TrainingAdvisor.advise(_grupoMuscular, fatiga, currentRpe: _rpe)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar serie'),
        actions: [
          IconButton(
            tooltip: 'Explorar ejercicios',
            icon: const Icon(AppIcons.search),
            onPressed: _elegirEjercicio,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _rutinaController,
            decoration: const InputDecoration(
              labelText: 'Rutina (ej. Torso, Pierna)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Autocomplete<String>(
            textEditingController: _ejercicioController,
            focusNode: _ejercicioFocusNode,
            optionsBuilder: (textEditingValue) {
              final busqueda = textEditingValue.text.trim().toLowerCase();
              if (busqueda.length < 2) {
                return const Iterable<String>.empty();
              }
              return exercises
                  .where(
                    (ejercicio) => ejercicio.toLowerCase().contains(busqueda),
                  )
                  .take(15);
            },
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
              return TextField(
                controller: controller,
                focusNode: focusNode,
                decoration: const InputDecoration(
                  labelText: 'Ejercicio',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) {
                  _selectedDefinition = null;
                  _ejercicio = v;
                  _clasificarEjercicio();
                },
                onSubmitted: (_) {
                  _clasificarEjercicio();
                  onSubmitted();
                },
              );
            },
            onSelected: (selection) {
              _selectedDefinition = null;
              _ejercicio = selection;
              _ejercicioController.text = selection;
              _ejercicioController.selection = TextSelection.collapsed(
                offset: selection.length,
              );
              _clasificarEjercicio();
            },
          ),
          if (_grupoMuscular.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                if (fatiga != null) _RecoveryDot(advice!.status),
                const SizedBox(width: 8),
                Chip(
                  label: Text(_grupoMuscular),
                  backgroundColor: _grupoMuscular == 'Sin clasificar'
                      ? Colors.orange.withValues(alpha: 0.2)
                      : null,
                ),
                if (fatiga != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    'Fatiga: $fatiga/10',
                    style: TextStyle(
                      fontSize: 12,
                      color: fatiga >= 7
                          ? Colors.red
                          : fatiga >= 4
                          ? Colors.amber
                          : Colors.green,
                    ),
                  ),
                ],
              ],
            ),
            if (advice != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: advice.status == RecoveryStatus.rest
                      ? Colors.red.withValues(alpha: 0.12)
                      : advice.status == RecoveryStatus.caution
                      ? Colors.amber.withValues(alpha: 0.12)
                      : Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: advice.status == RecoveryStatus.rest
                        ? Colors.red.withValues(alpha: 0.3)
                        : advice.status == RecoveryStatus.caution
                        ? Colors.amber.withValues(alpha: 0.3)
                        : Colors.green.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      advice.status == RecoveryStatus.rest
                          ? AppIcons.warning
                          : advice.status == RecoveryStatus.caution
                          ? AppIcons.info
                          : AppIcons.success,
                      color: advice.status == RecoveryStatus.rest
                          ? Colors.red
                          : advice.status == RecoveryStatus.caution
                          ? Colors.amber
                          : Colors.green,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        advice.rpe.label,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (advice != null && advice.warning != null) ...[
              const SizedBox(height: 6),
              _WarningCard(message: advice.warning!),
            ],
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Tipo: '),
              SegmentedButton<TipoSerie>(
                segments: const [
                  ButtonSegment(
                    value: TipoSerie.aproximacion,
                    label: Text('Aprox'),
                  ),
                  ButtonSegment(
                    value: TipoSerie.efectiva,
                    label: Text('Efectiva'),
                  ),
                ],
                selected: {_tipoSerie},
                onSelectionChanged: (s) => setState(() => _tipoSerie = s.first),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StepperInput(
                  label: 'Peso',
                  suffix: ' lbs',
                  value: _pesoLbs,
                  step: 2.5,
                  min: 0,
                  max: 600,
                  decimals: 1,
                  onChanged: (v) => setState(() => _pesoLbs = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StepperInput(
                  label: 'Reps',
                  value: _reps.toDouble(),
                  step: 1,
                  min: 0,
                  max: 100,
                  decimals: 0,
                  onChanged: (v) => setState(() => _reps = v.round()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          RpeSelector(
            value: _rpe,
            recommendedMin: advice?.rpe.min,
            recommendedMax: advice?.rpe.max,
            onChanged: (v) {
              setState(() {
                _rpe = v;
                _rir = null;
              });
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('RIR: '),
              for (int i = 0; i <= 5; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ChoiceChip(
                    label: Text('$i'),
                    selected: _rir == i,
                    onSelected: (selected) {
                      setState(() {
                        _rir = selected ? i : null;
                        if (_rir != null) _rpe = null;
                      });
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          StepperInput(
            label: 'Descanso',
            suffix: ' s',
            value: _descansoMin,
            step: 15,
            min: 0,
            max: 600,
            decimals: 0,
            onChanged: (v) => setState(() => _descansoMin = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ajusteController,
            decoration: const InputDecoration(
              labelText: 'Ajuste técnico / Dolor (opcional)',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) =>
                setState(() => _ajusteTecnicoDolor = v.isEmpty ? null : v),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _guardar,
            icon: const Icon(AppIcons.save),
            label: const Text('Guardar serie'),
          ),
        ],
      ),
    );
  }
}

class _RecoveryDot extends StatelessWidget {
  final RecoveryStatus status;
  const _RecoveryDot(this.status);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: status == RecoveryStatus.rest
            ? Colors.red
            : status == RecoveryStatus.caution
            ? Colors.amber
            : Colors.green,
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  final String message;
  const _WarningCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(AppIcons.warning, color: Colors.red, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
