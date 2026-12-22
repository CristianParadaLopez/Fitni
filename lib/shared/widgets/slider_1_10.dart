import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

enum StoplightMode { highIsGood, highIsBad, none }

class Slider1To10 extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final ValueChanged<int>? onChangeEnd;
  final StoplightMode stoplight;

  const Slider1To10({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.stoplight = StoplightMode.none,
  });

  Color? _backgroundColor() {
    switch (stoplight) {
      case StoplightMode.highIsGood:
        return stoplightColorHighIsGood(value);
      case StoplightMode.highIsBad:
        return stoplightColorHighIsBad(value);
      case StoplightMode.none:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = _backgroundColor();
    return Card(
      color: bg?.withValues(alpha: 0.2),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final badge = Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$value',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: bg != null && bg != AppColors.amarillo
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                );
                final title = Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                );
                if (constraints.maxWidth < 220) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const SizedBox(height: 4), badge],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 8),
                    badge,
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: bg,
                thumbColor: bg ?? Theme.of(context).colorScheme.primary,
                inactiveTrackColor: bg?.withValues(alpha: 0.3),
              ),
              child: Slider(
                min: 1,
                max: 10,
                divisions: 9,
                value: value.toDouble(),
                label: '$value',
                onChanged: (v) => onChanged(v.round()),
                onChangeEnd: (v) => onChangeEnd?.call(v.round()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
