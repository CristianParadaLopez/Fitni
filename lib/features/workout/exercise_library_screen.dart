import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import '../../core/models/exercise_definition.dart';
import '../../shared/widgets/exercise_media.dart';

class ExerciseLibraryScreen extends StatefulWidget {
  final bool seleccionar;
  final List<ExerciseDefinition>? exercises;
  const ExerciseLibraryScreen({
    super.key,
    this.seleccionar = false,
    this.exercises,
  });

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  late final Future<List<ExerciseDefinition>> _exercises =
      widget.exercises == null
      ? ExerciseDefinition.loadBundled()
      : Future.value(widget.exercises!);
  String _query = '';
  String? _muscle;

  Future<void> _showExercise(ExerciseDefinition exercise) async {
    final selected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .88,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text(
                exercise.nombre,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text('${exercise.grupoMuscular} · ${exercise.equipo}'),
              const SizedBox(height: 20),
              ExerciseAnimationPlayer(exercise: exercise),
              const SizedBox(height: 16),
              ExpansionTile(
                title: const Text('Ver fotografías de respaldo'),
                children: [
                  for (final path in exercise.imagenes)
                    ExercisePhoto(path: path, height: 180),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Cómo realizarlo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < exercise.instrucciones.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('${i + 1}. ${exercise.instrucciones[i]}'),
                ),
              const Text(
                'Fotografías: Free Exercise DB · Unlicense. '
                'Indicaciones en español: LooksMuscle.',
              ),
              if (widget.seleccionar) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(AppIcons.add),
                  label: const Text('Usar este ejercicio'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (selected == true && mounted) Navigator.pop(context, exercise);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explorar ejercicios')),
      body: FutureBuilder<List<ExerciseDefinition>>(
        future: _exercises,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudo abrir la biblioteca de ejercicios.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final exercises = snapshot.data!;
          final muscles = exercises.map((e) => e.grupoMuscular).toSet().toList()
            ..sort();
          final filtered = exercises
              .where(
                (exercise) =>
                    (_muscle == null || exercise.grupoMuscular == _muscle) &&
                    exercise.matches(_query),
              )
              .toList();
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Encuentra tu próximo ejercicio',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${exercises.length} ejercicios en español con '
                            'demostraciones disponibles sin conexión.',
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            onChanged: (value) =>
                                setState(() => _query = value),
                            decoration: const InputDecoration(
                              hintText: 'Buscar ejercicio, músculo o equipo',
                              prefixIcon: Icon(AppIcons.search),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: const Text('Todos'),
                                    selected: _muscle == null,
                                    onSelected: (_) =>
                                        setState(() => _muscle = null),
                                  ),
                                ),
                                for (final muscle in muscles)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(muscle),
                                      selected: _muscle == muscle,
                                      onSelected: (selected) => setState(
                                        () =>
                                            _muscle = selected ? muscle : null,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text('${filtered.length} resultados'),
                        ],
                      ),
                    ),
                  ),
                  if (filtered.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No hay coincidencias. Prueba otro nombre '
                          'o cambia el grupo muscular.',
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) => SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.crossAxisExtent >= 850
                              ? 3
                              : constraints.crossAxisExtent >= 550
                              ? 2
                              : 1,
                          mainAxisExtent: 294,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final exercise = filtered[index];
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _showExercise(exercise),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ExerciseVisual(
                                    exercise: exercise,
                                    height: 164,
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          exercise.nombre,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(exercise.grupoMuscular),
                                        Text(
                                          exercise.equipo,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }, childCount: filtered.length),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ExercisePhoto extends StatelessWidget {
  final String path;
  final double height;
  const ExercisePhoto({super.key, required this.path, this.height = 164});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Image.asset(
      path,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Demostración del ejercicio',
      errorBuilder: (_, error, stackTrace) => SizedBox(
        height: height,
        child: const Center(child: Text('Imagen no disponible')),
      ),
    ),
  );
}
