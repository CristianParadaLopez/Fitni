import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/workout_session_draft.dart';
import '../../core/models/workout_set.dart';
import '../progress/progress_providers.dart';
import '../../shared/widgets/exercise_media.dart';
import 'routine_providers.dart';
import 'routine_widgets.dart';
import 'workout_providers.dart';

class WorkoutSessionScreen extends ConsumerStatefulWidget {
  final WorkoutSessionDraft draft;
  final List<WorkoutSet> previous;
  final bool previousUnavailable;
  const WorkoutSessionScreen({
    super.key,
    required this.draft,
    this.previous = const [],
    this.previousUnavailable = false,
  });
  @override
  ConsumerState<WorkoutSessionScreen> createState() =>
      _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends ConsumerState<WorkoutSessionScreen> {
  late final Timer _ticker;
  DateTime? _restEndsAt;
  DateTime? _finishedAt;
  bool _saving = false;
  bool _allowExit = false;
  bool get _frozen => _finishedAt != null;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  String _duration(Duration duration) {
    final seconds = duration.inSeconds.clamp(0, 999999);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _finish() async {
    if (_saving) return;
    try {
      widget.draft.completedDocuments();
    } catch (_) {
      _message(
        'Completa al menos una serie con peso, repeticiones y RIR válidos.',
      );
      return;
    }
    if (!await confirmTraining(
      context,
      'Finalizar entrenamiento',
      'Se guardarán ${widget.draft.completedCount} series nuevas y la sesión '
          'en Firebase. Las series sin marcar no se guardarán. '
          'Tu historial anterior se conservará.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = true;
      _finishedAt ??= DateTime.now();
    });
    try {
      await ref
          .read(trainingRepositoryProvider)
          .finishSession(widget.draft, _finishedAt!);
      ref.invalidate(recentWorkoutSetsProvider);
      ref.invalidate(trainingHistoryProvider);
      ref.invalidate(exerciseRecordHistoryProvider);
      if (!mounted) return;
      setState(() => _allowExit = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context, true);
      });
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _message(trainingError(error));
      }
    }
  }

  Future<void> _exit() async {
    if (_saving) return;
    if (!await confirmTraining(
      context,
      'Salir del entrenamiento',
      'La sesión todavía no tiene un guardado confirmado. '
          '¿Quieres salir de esta pantalla?',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _allowExit = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  void _toggle(SessionExerciseDraft e, SessionSetDraft s) {
    if (_frozen) return;
    if (!s.completada && !s.valid) {
      _message(
        'Introduce peso válido, entre 1 y 100 repeticiones y un RIR de 0 a 5.',
      );
      return;
    }
    setState(() {
      s.completada = !s.completada;
      s.fechaCompletada = s.completada ? DateTime.now() : null;
      if (s.completada) {
        _restEndsAt = DateTime.now().add(
          Duration(seconds: e.template.descansoSegundos),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final rest = _restEndsAt?.difference(DateTime.now()) ?? Duration.zero;
    return PopScope(
      canPop: _allowExit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Entrenamiento'),
          actions: [
            TextButton(
              onPressed: _saving ? null : _finish,
              child: Text(_saving ? 'Guardando…' : 'Finalizar'),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Text(
                  draft.routine.nombre,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    _stat(
                      'Tiempo',
                      _duration(
                        (_finishedAt ?? DateTime.now()).difference(
                          draft.inicio,
                        ),
                      ),
                    ),
                    _stat('Volumen', '${draft.volumen.toStringAsFixed(0)} lbs'),
                    _stat(
                      'Series',
                      '${draft.completedCount} / ${draft.totalCount}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'El entrenamiento se guarda al finalizar. '
                  'Evita cerrar o recargar esta página mientras entrenas.',
                ),
                if (widget.previousUnavailable)
                  const Text(
                    'No se pudo cargar el entrenamiento anterior. '
                    'Puedes continuar sin esos datos.',
                  ),
                if (_frozen)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Registro preparado. Si falló el guardado, pulsa '
                      'Finalizar para reintentarlo sin duplicar las series.',
                    ),
                  ),
                Card(
                  child: ListTile(
                    leading: const Icon(AppIcons.timer),
                    title: Text(
                      rest.isNegative || rest == Duration.zero
                          ? 'Descanso listo'
                          : 'Descanso: ${_duration(rest)}',
                    ),
                    trailing: TextButton(
                      onPressed: () => setState(() => _restEndsAt = null),
                      child: const Text('Omitir'),
                    ),
                  ),
                ),
                for (var i = 0; i < draft.ejercicios.length; i++) _exercise(i),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(String title, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title),
      Text(
        value,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ],
  );

  Widget _exercise(int index) {
    final e = widget.draft.ejercicios[index];
    final definition = e.template.exercise;
    final previous = WorkoutSessionDraft.previousFor(
      definition.nombre,
      widget.previous,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => showExerciseAnimation(context, definition),
              child: Row(
                children: [
                  ExerciseThumbnail(exercise: definition),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          definition.nombre,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        Text(
                          '${definition.grupoMuscular} · Descanso ${e.template.descansoSegundos} s',
                        ),
                      ],
                    ),
                  ),
                  const Icon(AppIcons.info, size: 20),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: ValueKey('session-note-$index'),
              initialValue: e.notas,
              enabled: !_frozen && !_saving,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Notas técnicas / dolor',
                counterText: '',
              ),
              onChanged: (value) => e.notas = value,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 300,
                child: Column(
                  children: [
                    const Row(
                      children: [
                        SizedBox(
                          width: 30,
                          child: Text(
                            'Serie',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: 62, child: Text('Anterior')),
                        SizedBox(width: 62, child: Text('lbs')),
                        SizedBox(width: 48, child: Text('Reps')),
                        SizedBox(width: 54, child: Text('RIR')),
                        SizedBox(
                          width: 44,
                          child: Icon(AppIcons.check, size: 18),
                        ),
                      ],
                    ),
                    for (var j = 0; j < e.series.length; j++)
                      _setRow(
                        index,
                        j,
                        e,
                        j < previous.length ? previous[j] : null,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _frozen || _saving || widget.draft.totalCount >= 200
                  ? null
                  : () => setState(
                      () =>
                          e.series.add(SessionSetDraft(reps: e.template.reps)),
                    ),
              icon: const Icon(AppIcons.add),
              label: const Text('Añadir serie'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _setRow(
    int exerciseIndex,
    int index,
    SessionExerciseDraft e,
    WorkoutSet? prev,
  ) {
    final s = e.series[index];
    final locked = s.completada || _frozen || _saving;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: s.completada ? const Color(0xFFDDF7CF) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: s.tipo == TipoSerie.aproximacion
                  ? 'Serie de aproximación'
                  : 'Serie efectiva',
              onPressed: locked
                  ? null
                  : () => setState(
                      () => s.tipo = s.tipo == TipoSerie.efectiva
                          ? TipoSerie.aproximacion
                          : TipoSerie.efectiva,
                    ),
              icon: Text(
                s.tipo == TipoSerie.aproximacion ? 'A' : '${index + 1}',
              ),
            ),
          ),
          SizedBox(
            width: 62,
            child: Text(
              prev == null
                  ? '—'
                  : '${prev.pesoLbs?.toStringAsFixed(0) ?? '—'} × ${prev.reps ?? '—'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          SizedBox(
            width: 62,
            child: Padding(
              padding: const EdgeInsets.only(right: 5),
              child: TextFormField(
                key: ValueKey('weight-$exerciseIndex-$index'),
                initialValue: s.peso.toStringAsFixed(0),
                enabled: !locked,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                ),
                onChanged: (v) => s.peso =
                    double.tryParse(v.replaceAll(',', '.')) ?? double.nan,
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(right: 5),
              child: TextFormField(
                key: ValueKey('reps-$exerciseIndex-$index'),
                initialValue: '${s.reps}',
                enabled: !locked,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                ),
                onChanged: (v) => s.reps = int.tryParse(v) ?? 0,
              ),
            ),
          ),
          SizedBox(
            width: 54,
            child: DropdownButton<int>(
              isExpanded: true,
              value: s.rir,
              hint: const Text('RIR'),
              items: List.generate(
                6,
                (i) => DropdownMenuItem(value: i, child: Text('$i')),
              ),
              onChanged: locked ? null : (v) => setState(() => s.rir = v),
            ),
          ),
          SizedBox(
            width: 44,
            child: Checkbox(
              key: ValueKey('done-$exerciseIndex-$index'),
              value: s.completada,
              onChanged: _frozen || _saving ? null : (_) => _toggle(e, s),
            ),
          ),
        ],
      ),
    );
  }
}
