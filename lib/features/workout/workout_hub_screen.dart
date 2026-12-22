import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/routine.dart';
import '../../core/models/workout_session_draft.dart';
import '../../core/models/workout_set.dart';
import '../../core/theme/app_icons.dart';
import 'exercise_library_screen.dart';
import 'routine_editor_screen.dart';
import 'routine_providers.dart';
import 'routine_widgets.dart';
import 'workout_providers.dart';
import 'workout_screen.dart';
import 'workout_session_screen.dart';

class WorkoutHubScreen extends ConsumerStatefulWidget {
  const WorkoutHubScreen({super.key});
  @override
  ConsumerState<WorkoutHubScreen> createState() => _WorkoutHubScreenState();
}

class _WorkoutHubScreenState extends ConsumerState<WorkoutHubScreen> {
  bool _starting = false;
  final _expanded = <String>{};

  Future<void> _start(Routine routine) async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final id = ref.read(trainingRepositoryProvider).newSessionId();
      var recent = <WorkoutSet>[];
      var unavailable = false;
      try {
        recent = await ref
            .read(recentWorkoutSetsProvider.future)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        unavailable = true;
      }
      if (!mounted) return;
      final completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WorkoutSessionScreen(
            draft: WorkoutSessionDraft(
              id: id,
              routine: routine,
              inicio: DateTime.now(),
            ),
            previous: recent,
            previousUnavailable: unavailable,
          ),
        ),
      );
      if (completed == true && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Entrenamiento guardado')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(trainingError(error))));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final routines = ref.watch(routinesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entreno'),
        actions: [
          IconButton(
            tooltip: 'Actualizar rutinas',
            onPressed: () => ref.invalidate(routinesProvider),
            icon: const Icon(AppIcons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Tu próximo\nentrenamiento',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Prepara tu rutina. Concéntrate en cada serie.',
                      ),
                      const SizedBox(height: 24),
                      _section('Inicio rápido'),
                      const SizedBox(height: 8),
                      Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: _iconTile(AppIcons.note),
                          title: const Text('Registrar una serie'),
                          subtitle: const Text(
                            'Un registro rápido, sin iniciar rutina',
                          ),
                          trailing: const Icon(AppIcons.next, size: 18),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const WorkoutScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      _section('Mis rutinas'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const RoutineEditorScreen(),
                              ),
                            ),
                            icon: const Icon(AppIcons.add, size: 19),
                            label: const Text('Crear rutina'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ExerciseLibraryScreen(),
                              ),
                            ),
                            icon: const Icon(AppIcons.search, size: 19),
                            label: const Text('Explorar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),
              routines.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (error, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(trainingError(error)),
                      ),
                    ),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                _iconTile(AppIcons.layers),
                                const SizedBox(height: 16),
                                Text(
                                  'Dale forma a tu rutina',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Elige ejercicios con demostraciones, '
                                  'ordénalos y prepara tus series.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (_, index) => _routine(items[index]),
                    ),
                  );
                },
              ),
              if ((routines.asData?.value.length ?? 0) == 50)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Se muestran las 50 rutinas más recientes.'),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title) =>
      Text(title, style: Theme.of(context).textTheme.titleLarge);

  Widget _iconTile(IconData icon) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(icon, color: Theme.of(context).colorScheme.primary),
  );

  Widget _routine(Routine routine) {
    final expanded = _expanded.contains(routine.id);
    final visible = expanded ? routine.ejercicios : routine.ejercicios.take(3);
    final series = routine.ejercicios.fold(0, (count, e) => count + e.series);
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(routine.nombre, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              '${routine.ejercicios.length} ejercicios · $series series',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
            for (final row in visible)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    ExerciseThumbnail(exercise: row.exercise, size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.exercise.nombre,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${row.series} series × ${row.reps} reps',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (routine.ejercicios.length > 3)
              TextButton(
                onPressed: () => setState(() {
                  expanded
                      ? _expanded.remove(routine.id)
                      : _expanded.add(routine.id);
                }),
                child: Text(
                  expanded
                      ? 'Ver menos ejercicios'
                      : 'Ver ${routine.ejercicios.length - 3} ejercicios más',
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _starting
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RoutineEditorScreen(routine: routine),
                      ),
                    ),
              icon: const Icon(AppIcons.settings, size: 18),
              label: const Text('Editar o crear variante'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _starting ? null : () => _start(routine),
              icon: const Icon(AppIcons.play, size: 18),
              label: Text(_starting ? 'Preparando…' : 'Iniciar rutina'),
            ),
          ],
        ),
      ),
    );
  }
}
