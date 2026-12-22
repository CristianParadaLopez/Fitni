import 'package:flutter/material.dart';
import 'package:flutter_body_atlas/flutter_body_atlas.dart';
import '../../core/utils/muscle_atlas_mapping.dart';

class MuscleBodyView extends StatefulWidget {
  final Map<String, num> valores;
  final Color Function(num) colorFor;
  final void Function(String grupo)? onMuscleTap;

  const MuscleBodyView({
    super.key,
    required this.valores,
    required this.colorFor,
    this.onMuscleTap,
  });

  @override
  State<MuscleBodyView> createState() => _MuscleBodyViewState();
}

class _MuscleBodyViewState extends State<MuscleBodyView> {
  bool _showFront = true;

  @override
  Widget build(BuildContext context) {
    final resolver = const MuscleResolver();
    final valoresLower = widget.valores.map(
      (k, v) => MapEntry(k.toLowerCase(), v),
    );

    final colorMapping = <MuscleInfo, Color?>{};
    for (final entry in kGrupoToAtlasIds.entries) {
      final grupo = entry.key;
      final ids = entry.value;
      final valor = valoresLower[grupo];
      if (valor == null) continue;
      final color = widget.colorFor(valor);
      for (final id in ids) {
        final info = resolver.tryById(id);
        if (info != null) {
          colorMapping[info] = color;
        }
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 380,
          child: BodyAtlasView<MuscleInfo>(
            view: _showFront ? AtlasAsset.musclesFront : AtlasAsset.musclesBack,
            resolver: resolver,
            colorMapping: colorMapping,
            onTapElement: widget.onMuscleTap == null
                ? null
                : (info) {
                    for (final entry in kGrupoToAtlasIds.entries) {
                      if (entry.value.contains(info.id)) {
                        widget.onMuscleTap!(entry.key);
                        return;
                      }
                    }
                    // fallback: normalizar key para casos donde el caller usa otro casing
                    final idLower = info.id.toLowerCase();
                    for (final entry in kGrupoToAtlasIds.entries) {
                      if (entry.value.any(
                        (id) => id.toLowerCase() == idLower,
                      )) {
                        widget.onMuscleTap!(entry.key);
                        return;
                      }
                    }
                  },
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Frente')),
            ButtonSegment(value: false, label: Text('Espalda')),
          ],
          selected: {_showFront},
          onSelectionChanged: (v) => setState(() => _showFront = v.first),
        ),
      ],
    );
  }
}
