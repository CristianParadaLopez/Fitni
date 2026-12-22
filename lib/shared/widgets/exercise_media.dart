import 'package:flutter/material.dart';
import '../../core/models/exercise_definition.dart';
import '../../core/theme/app_icons.dart';

/// Miniatura anatómica estática. No reproduce todos los GIF de una lista.
class ExerciseVisual extends StatelessWidget {
  final ExerciseDefinition exercise;
  final double height;
  const ExerciseVisual({super.key, required this.exercise, this.height = 164});

  @override
  Widget build(BuildContext context) {
    final path = exercise.animacionAsset;
    return ColoredBox(
      color: Colors.white,
      child: SizedBox(
        height: height,
        child: path == null
            ? _unavailable()
            : TickerMode(
                enabled: false,
                child: Image.asset(
                  path,
                  semanticLabel: 'Demostración anatómica de ${exercise.nombre}',
                  height: height,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, stackTrace) => _unavailable(),
                ),
              ),
      ),
    );
  }

  Widget _unavailable() => const Center(
    child: Icon(AppIcons.workout, semanticLabel: 'Sin animación disponible'),
  );
}

/// Un solo reproductor activo en la ficha; respeta pausa y accesibilidad.
class ExerciseAnimationPlayer extends StatefulWidget {
  final ExerciseDefinition exercise;
  const ExerciseAnimationPlayer({super.key, required this.exercise});
  @override
  State<ExerciseAnimationPlayer> createState() =>
      _ExerciseAnimationPlayerState();
}

class _ExerciseAnimationPlayerState extends State<ExerciseAnimationPlayer>
    with WidgetsBindingObserver {
  bool _playing = true;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didUpdateWidget(ExerciseAnimationPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) _playing = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) {
      setState(() => _foreground = state == AppLifecycleState.resumed);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.exercise.animacionAsset;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final playing = _playing && _foreground && !reduceMotion;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Animación del ejercicio'),
        const SizedBox(height: 8),
        ColoredBox(
          color: Colors.white,
          child: SizedBox(
            height: 260,
            width: double.infinity,
            child: path == null
                ? const Center(
                    child: Text('Este ejercicio aún no tiene animación.'),
                  )
                : TickerMode(
                    enabled: playing,
                    child: Image.asset(
                      path,
                      key: ValueKey(path),
                      height: 260,
                      fit: BoxFit.contain,
                      semanticLabel:
                          'Animación anatómica de ${widget.exercise.nombre}',
                      errorBuilder: (_, error, stackTrace) =>
                          const Center(child: Text('Animación no disponible.')),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        if (widget.exercise.animacionNota != null)
          Text(widget.exercise.animacionNota!, textAlign: TextAlign.center),
        if (path != null)
          OutlinedButton.icon(
            onPressed: reduceMotion
                ? null
                : () => setState(() => _playing = !_playing),
            icon: Icon(playing ? AppIcons.pause : AppIcons.play),
            label: Text(playing ? 'Pausar' : 'Reproducir'),
          ),
        if (reduceMotion)
          const Text(
            'Movimiento desactivado según tus ajustes de accesibilidad.',
          ),
        const SizedBox(height: 8),
        const Text(
          'Animaciones: ExerciseDB / AscendAPI.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

Future<void> showExerciseAnimation(
  BuildContext context,
  ExerciseDefinition exercise,
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(exercise.nombre),
    content: SizedBox(
      width: 450,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExerciseAnimationPlayer(exercise: exercise),
            const SizedBox(height: 16),
            Text('${exercise.grupoMuscular} · ${exercise.equipo}'),
            for (final step in exercise.instrucciones)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(step),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cerrar'),
      ),
    ],
  ),
);
