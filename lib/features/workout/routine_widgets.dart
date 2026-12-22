import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/models/exercise_definition.dart';
import '../../shared/widgets/exercise_media.dart';
import '../../core/services/training_repository.dart';

String trainingError(Object error) {
  if (error is RoutineConflictException) return error.message;
  if (error is FirebaseException) {
    if (error.code == 'resource-exhausted') {
      return 'Se agotó la cuota de Firebase. Conserva esta pantalla y vuelve a '
          'intentarlo cuando se restablezca.';
    }
    if (error.code == 'permission-denied') {
      return 'Firebase no permitió guardar los datos. Revisa las reglas de acceso.';
    }
    if (error.code == 'unavailable') {
      return 'No hay conexión con Firebase. Tus cambios siguen en esta pantalla.';
    }
  }
  return 'No se pudo completar la operación. Tus cambios siguen en esta pantalla.';
}

Future<bool> confirmTraining(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    ) ??
    false;

class ExerciseThumbnail extends StatelessWidget {
  final ExerciseDefinition exercise;
  final double size;
  const ExerciseThumbnail({super.key, required this.exercise, this.size = 60});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      width: size,
      height: size,
      child: InkWell(
        onTap: () => showExerciseAnimation(context, exercise),
        child: ExerciseVisual(exercise: exercise, height: size),
      ),
    ),
  );
}

class RoutineExercisePicker extends StatefulWidget {
  final List<ExerciseDefinition> exercises;
  final bool singleSelection;
  const RoutineExercisePicker({
    super.key,
    required this.exercises,
    this.singleSelection = false,
  });
  @override
  State<RoutineExercisePicker> createState() => _RoutineExercisePickerState();
}

class _RoutineExercisePickerState extends State<RoutineExercisePicker> {
  final _selected = <String>{};
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final items = widget.exercises.where((e) => e.matches(_query)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.singleSelection
              ? 'Cambiar ejercicio o variante'
              : 'Añadir ejercicios',
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar ejercicio, músculo o equipo',
                prefixIcon: Icon(AppIcons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final e = items[index];
                return CheckboxListTile(
                  secondary: ExerciseThumbnail(exercise: e),
                  title: Text(e.nombre),
                  subtitle: Text('${e.grupoMuscular} · ${e.equipo}'),
                  value: _selected.contains(e.id),
                  onChanged: (selected) => setState(() {
                    if (selected == true && widget.singleSelection) {
                      _selected.clear();
                    }
                    selected == true
                        ? _selected.add(e.id)
                        : _selected.remove(e.id);
                  }),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _selected.isEmpty
                ? null
                : () => Navigator.pop(
                    context,
                    widget.exercises
                        .where((e) => _selected.contains(e.id))
                        .toList(),
                  ),
            child: Text(
              widget.singleSelection
                  ? 'Usar este ejercicio'
                  : 'Añadir (${_selected.length})',
            ),
          ),
        ),
      ),
    );
  }
}
