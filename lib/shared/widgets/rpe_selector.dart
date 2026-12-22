import 'package:flutter/material.dart';

class RpeSelector extends StatelessWidget {
  final double? value;
  final double? recommendedMin;
  final double? recommendedMax;
  final ValueChanged<double> onChanged;

  const RpeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.recommendedMin,
    this.recommendedMax,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('RPE', style: Theme.of(context).textTheme.titleSmall),
            if (recommendedMin != null && recommendedMax != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Recomendado: ${recommendedMin!.toInt()}-${recommendedMax!.toInt()}',
                  style: const TextStyle(fontSize: 11, color: Colors.blue),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(10, (i) {
            final rpe = (i + 1).toDouble();
            final selected = value == rpe;
            final inRange =
                recommendedMin != null &&
                recommendedMax != null &&
                rpe >= recommendedMin! &&
                rpe <= recommendedMax!;
            final borderWidth = value != null && rpe == value!.roundToDouble()
                ? 3.0
                : 1.0;
            return GestureDetector(
              onTap: () => onChanged(rpe),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : inRange
                      ? Colors.blue.withValues(alpha: 0.15)
                      : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : inRange
                        ? Colors.blue.withValues(alpha: 0.4)
                        : Colors.grey,
                    width: borderWidth,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected || inRange
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: selected
                          ? Colors.white
                          : inRange
                          ? Colors.blue
                          : Colors.grey,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        if (recommendedMin != null && recommendedMax != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Rango recomendado según fatiga',
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.withValues(alpha: 0.7),
              ),
            ),
          ),
      ],
    );
  }
}
