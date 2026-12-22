import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:flutter/material.dart';

class StepperInput extends StatelessWidget {
  final String label;
  final String? suffix;
  final double value;
  final ValueChanged<double> onChanged;
  final double step;
  final double min;
  final double max;
  final int decimals;

  const StepperInput({
    super.key,
    required this.label,
    this.suffix,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 0,
    this.max = 999,
    this.decimals = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
            IconButton(
              icon: const Icon(AppIcons.removeCircle),
              onPressed: value - step >= min
                  ? () => onChanged((value - step))
                  : null,
            ),
            SizedBox(
              width: 64,
              child: Text(
                '${value.toStringAsFixed(decimals)}${suffix ?? ''}',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(AppIcons.addCircle),
              onPressed: value + step <= max
                  ? () => onChanged((value + step))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
