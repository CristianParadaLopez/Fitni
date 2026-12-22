import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/exercise_definition.dart';
import '../../core/models/routine.dart';
import '../../core/services/training_repository.dart';
import 'routine_providers.dart';
import 'routine_widgets.dart';

class RoutineEditorScreen extends ConsumerStatefulWidget {
  final Routine? routine;
  const RoutineEditorScreen({super.key, this.routine});
  @override
  ConsumerState<RoutineEditorScreen> createState() =>
      _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends ConsumerState<RoutineEditorScreen> {
  final _name = TextEditingController();
  final _rows = <RoutineExercise>[];
  Routine? _prepared;
  bool? _copyIntent;
  String? _editId;
  late final TrainingRepository _repository;
  bool _saving = false;
  bool _allowExit = false;
  bool _dirty = false;
  bool get _editing => widget.routine != null;

  @override
  void initState() {
    super.initState();
    _repository = ref.read(trainingRepositoryProvider);
    final source = widget.routine;
    if (source != null) {
      _name.text = source.nombre;
      _rows.addAll(source.ejercicios.map((row) => row.copy()));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    try {
      final library = await ref.read(bundledExercisesProvider.future);
      if (!mounted) return;
      final selected = await Navigator.of(context)
          .push<List<ExerciseDefinition>>(
            MaterialPageRoute(
              builder: (_) => RoutineExercisePicker(
                exercises: library
                    .where((e) => !_rows.any((r) => r.exercise.id == e.id))
                    .toList(),
              ),
            ),
          );
      if (selected != null && mounted) {
        if (_rows.length + selected.length > 20) {
          _message('Puedes añadir hasta 20 ejercicios.');
          return;
        }
        setState(() {
          _rows.addAll(selected.map((e) => RoutineExercise(exercise: e)));
          _dirty = true;
        });
      }
    } catch (_) {
      if (mounted) _message('No se pudo abrir la biblioteca local.');
    }
  }

  Future<void> _replace(int index) async {
    try {
      final library = await ref.read(bundledExercisesProvider.future);
      if (!mounted) return;
      final unavailable = _rows.map((r) => r.exercise.id).toSet()
        ..remove(_rows[index].exercise.id);
      final selected = await Navigator.of(context)
          .push<List<ExerciseDefinition>>(
            MaterialPageRoute(
              builder: (_) => RoutineExercisePicker(
                exercises: library
                    .where((e) => !unavailable.contains(e.id))
                    .toList(),
                singleSelection: true,
              ),
            ),
          );
      if (!mounted || selected == null || selected.isEmpty) return;
      final old = _rows[index];
      setState(() {
        _rows[index] = RoutineExercise(
          exercise: selected.single,
          series: old.series,
          reps: old.reps,
          descansoSegundos: old.descansoSegundos,
          notas: old.notas,
        );
        _dirty = true;
      });
    } catch (_) {
      if (mounted) _message('No se pudo cambiar el ejercicio.');
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save({bool asCopy = false}) async {
    if (_saving || (_prepared != null && _copyIntent != asCopy)) return;
    var name = _name.text.trim();
    if (asCopy && name == widget.routine?.nombre) {
      const suffix = ' (variante)';
      name =
          '${name.substring(0, name.length.clamp(0, 80 - suffix.length))}$suffix';
    }
    final routine = _prepared ?? Routine(nombre: name, ejercicios: _rows);
    if (routine.validationError != null) {
      _message(routine.validationError!);
      return;
    }
    if (!await confirmTraining(
      context,
      asCopy
          ? 'Guardar nueva variante'
          : _editing
          ? 'Guardar cambios'
          : 'Guardar rutina',
      _editing && !asCopy
          ? 'Se actualizará esta plantilla para futuros entrenamientos. '
                'No cambiarán tus sesiones iniciadas ni tu historial.'
          : 'Se creará una rutina nueva en tu cuenta de Firebase. '
                'No se cambiará ninguna rutina existente ni serie de tu historial.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      FocusScope.of(context).unfocus();
      if (!identical(_repository, ref.read(trainingRepositoryProvider))) {
        throw StateError('La sesión cambió. Vuelve a abrir el editor.');
      }
      _copyIntent ??= asCopy;
      _prepared ??= Routine(
        id: _editing && !asCopy
            ? widget.routine!.id
            : _repository.newRoutineId(),
        nombre: routine.nombre,
        ejercicios: routine.ejercicios.map((e) => e.copy()).toList(),
        revision: _editing && !asCopy ? widget.routine!.revision : 0,
      );
      if (_editing && !asCopy) {
        _editId ??= _repository.newRoutineId();
        await _repository.updateRoutine(
          _prepared!,
          expectedRevision: widget.routine!.revision,
          editId: _editId!,
        );
      } else {
        await _repository.saveRoutine(_prepared!);
      }
      ref.invalidate(routinesProvider);
      if (!mounted) return;
      setState(() => _allowExit = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context, true);
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          if (error is RoutineConflictException) {
            _prepared = null;
            _copyIntent = null;
            _editId = null;
          }
        });
        _message(trainingError(error));
      }
    }
  }

  Future<void> _exit() async {
    if (_saving) return;
    if (_dirty || _prepared != null) {
      if (!await confirmTraining(
        context,
        'Salir del editor',
        'Los cambios que no has guardado se descartarán.',
      )) {
        return;
      }
    }
    if (!mounted) return;
    setState(() => _allowExit = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _allowExit,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _exit();
    },
    child: Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar rutina' : 'Crear rutina')),
      body: AbsorbPointer(
        absorbing: _saving || _prepared != null,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _name,
                  onChanged: (_) => _dirty = true,
                  readOnly: _prepared != null,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la rutina',
                    hintText: 'Por ejemplo: Torso y brazos',
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Elige los ejercicios y prepara tus series.'),
                const SizedBox(height: 12),
                for (var i = 0; i < _rows.length; i++) _exerciseCard(i),
                OutlinedButton.icon(
                  onPressed: _add,
                  icon: const Icon(AppIcons.add),
                  label: const Text('Añadir ejercicios'),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: _saving || (_prepared != null && _copyIntent == true)
                    ? null
                    : () => _save(),
                icon: const Icon(AppIcons.save),
                label: Text(
                  _saving
                      ? 'Guardando…'
                      : _editing
                      ? 'Guardar cambios'
                      : 'Guardar rutina',
                ),
              ),
              if (_editing) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed:
                      _saving || (_prepared != null && _copyIntent == false)
                      ? null
                      : () => _save(asCopy: true),
                  child: const Text('Guardar como nueva variante'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _exerciseCard(int index) {
    final row = _rows[index];
    return Card(
      key: ValueKey('routine-row-${row.exercise.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExerciseThumbnail(exercise: row.exercise),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    row.exercise.nombre,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opciones del ejercicio',
                  onSelected: (value) {
                    if (value == 'replace') {
                      _replace(index);
                      return;
                    }
                    setState(() {
                      _dirty = true;
                      if (value == 'remove') {
                        _rows.removeAt(index);
                        return;
                      }
                      final target = value == 'up' ? index - 1 : index + 1;
                      final removed = _rows.removeAt(index);
                      _rows.insert(target, removed);
                    });
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'replace',
                      child: Text('Cambiar ejercicio o variante'),
                    ),
                    if (index > 0)
                      const PopupMenuItem(value: 'up', child: Text('Subir')),
                    if (index < _rows.length - 1)
                      const PopupMenuItem(value: 'down', child: Text('Bajar')),
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Quitar de la rutina'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              children: [
                _number('Series', row.series, 1, 10, (v) => row.series = v),
                const Divider(height: 1),
                _number('Repeticiones', row.reps, 1, 100, (v) => row.reps = v),
                const Divider(height: 1),
                _number(
                  'Descanso (s)',
                  row.descansoSegundos,
                  0,
                  600,
                  (v) => row.descansoSegundos = v,
                  step: 15,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: ValueKey('note-${row.exercise.id}'),
              initialValue: row.notas,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Notas técnicas (opcional)',
              ),
              onChanged: (v) {
                row.notas = v;
                _dirty = true;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _number(
    String label,
    int value,
    int min,
    int max,
    void Function(int) change, {
    int step = 1,
  }) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(child: Text(label)),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Reducir $label',
            onPressed: value <= min
                ? null
                : () => setState(() {
                    change((value - step).clamp(min, max));
                    _dirty = true;
                  }),
            icon: const Icon(AppIcons.remove, size: 18),
          ),
          SizedBox(
            width: 42,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: 'Aumentar $label',
            onPressed: value >= max
                ? null
                : () => setState(() {
                    change((value + step).clamp(min, max));
                    _dirty = true;
                  }),
            icon: const Icon(AppIcons.add, size: 18),
          ),
        ],
      ),
    ],
  );
}
