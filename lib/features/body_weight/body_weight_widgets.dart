import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/models/body_weight.dart';
import '../../core/services/body_weight_repository.dart';
import '../../core/theme/app_icons.dart';
import '../progress/training_history_provider.dart';
import '../workout/routine_widgets.dart';
import 'body_weight_providers.dart';

Future<bool> showBodyWeightEntry(BuildContext context, WidgetRef ref) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _BodyWeightEntry(),
      ) ??
      false;
}

class BodyWeightRecordButton extends ConsumerWidget {
  const BodyWeightRecordButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
    onPressed: () => showBodyWeightEntry(context, ref),
    icon: const Icon(AppIcons.add),
    label: const Text('Registrar peso'),
  );
}

class BodyWeightQuickCard extends ConsumerWidget {
  const BodyWeightQuickCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(latestBodyWeightProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Peso corporal'),
            state.when(
              skipLoadingOnReload: false,
              skipLoadingOnRefresh: false,
              loading: () => const Text('Cargando mediciones…'),
              error: (_, _) =>
                  const Text('No se pudo cargar la última medición.'),
              data: (weight) => Text(
                weight == null
                    ? 'Sin mediciones registradas.'
                    : weight.collection == 'dailyLogs'
                    ? 'Último peso en registro diario: ${weight.formattedPounds} lb · ${weight.formattedDate}'
                    : 'Última medición cargada: ${weight.formattedPounds} lb · ${weight.formattedDate}',
              ),
            ),
            const BodyWeightRecordButton(),
          ],
        ),
      ),
    );
  }
}

class _BodyWeightEntry extends ConsumerStatefulWidget {
  const _BodyWeightEntry();
  @override
  ConsumerState<_BodyWeightEntry> createState() => _BodyWeightEntryState();
}

class _BodyWeightEntryState extends ConsumerState<_BodyWeightEntry> {
  final _form = GlobalKey<FormState>();
  final _weight = TextEditingController();
  late final String? _uid;
  late final BodyWeightRepository _repository;
  DateTime _day = DateTime.now();
  BodyWeight? _prepared;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _uid = ref.read(bodyWeightUidProvider);
    _repository = ref.read(bodyWeightRepositoryProvider);
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  String? _validate(String? text) {
    final input = text?.trim() ?? '';
    final value = double.tryParse(input.replaceAll(',', '.'));
    if (!RegExp(r'^\d{1,4}([.,]\d{1,2})?$').hasMatch(input) ||
        value == null ||
        !value.isFinite ||
        value <= 0 ||
        value > 1500) {
      return 'Escribe tu peso en libras, con hasta dos decimales.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final pounds = double.parse(_weight.text.trim().replaceAll(',', '.'));
    final date =
        '${_day.day.toString().padLeft(2, '0')}/${_day.month.toString().padLeft(2, '0')}/${_day.year}';
    if (!await confirmTraining(
      context,
      'Confirmar peso',
      'Guardar ${pounds.toStringAsFixed(2)} lb para el $date. No se rellenarán otros días.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_uid == null ||
          _uid != ref.read(bodyWeightUidProvider) ||
          !identical(_repository, ref.read(bodyWeightRepositoryProvider))) {
        throw StateError('La sesión cambió.');
      }
      _prepared ??= BodyWeight.manual(
        id: _repository.newId(_uid),
        day: _day,
        pounds: pounds,
      );
      await _repository.create(_uid, _prepared!);
      if (!mounted) return;
      if (_uid != ref.read(bodyWeightUidProvider)) {
        throw StateError('La sesión cambió.');
      }
      for (final range in TimeRange.values) {
        ref.invalidate(bodyWeightHistoryProvider(range));
      }
      ref.invalidate(latestBodyWeightProvider);
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error =
              'No se pudo guardar. Tus datos siguen aquí; puedes reintentar explícitamente sin duplicar la medición.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: const Text('Registrar peso corporal'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextButton.icon(
                onPressed: _saving || _prepared != null
                    ? null
                    : () async {
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: _day,
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                        );
                        if (selected != null && mounted) {
                          setState(() => _day = selected);
                        }
                      },
                icon: const Icon(AppIcons.calendar),
                label: Text(
                  '${_day.day.toString().padLeft(2, '0')}/${_day.month.toString().padLeft(2, '0')}/${_day.year}',
                ),
              ),
              TextFormField(
                key: const ValueKey('body-weight-input'),
                controller: _weight,
                readOnly: _saving || _prepared != null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Peso en libras',
                  suffixText: 'lb',
                ),
                validator: _validate,
              ),
              const SizedBox(height: 12),
              const Text(
                'Registra solo una medición real. No necesitas pesarte todos los días.',
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando…' : 'Guardar peso'),
        ),
      ],
    ),
  );
}

class BodyWeightHistoryCard extends ConsumerWidget {
  final TimeRange range;
  const BodyWeightHistoryCard({super.key, required this.range});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bodyWeightHistoryProvider(range));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Peso corporal',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const BodyWeightRecordButton(),
              ],
            ),
            state.when(
              skipLoadingOnReload: false,
              skipLoadingOnRefresh: false,
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Column(
                children: [
                  Text(bodyWeightError(error)),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(bodyWeightHistoryProvider(range)),
                    child: const Text('Reintentar carga'),
                  ),
                ],
              ),
              data: (history) {
                final items = history.items;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Sin mediciones de peso en este rango. Prueba con Todo.',
                        ),
                      )
                    else ...[
                      Text(
                        items.last.collection == 'dailyLogs'
                            ? 'Último peso en registro diario: ${items.last.formattedPounds} lb · ${items.last.formattedDate}'
                            : 'Última medición cargada: ${items.last.formattedPounds} lb · ${items.last.formattedDate}',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${items.length} mediciones reales. Los días sin anotación no se rellenan.',
                      ),
                      if (items.length > 1) ...[
                        Text(
                          'Variación en el rango cargado: '
                          '${(items.last.pesoCorporalLbs - items.first.pesoCorporalLbs).toStringAsFixed(2)} lb',
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 200,
                          child: _WeightChart(items: items),
                        ),
                      ],
                      ExpansionTile(
                        title: const Text('Ver mediciones y fechas'),
                        children: [
                          for (final item in items.reversed)
                            ListTile(
                              title: Text('${item.formattedPounds} lb'),
                              subtitle: Text(
                                '${item.formattedDate}'
                                '${item.collection == 'dailyLogs' ? ' · Valor heredado de registro diario' : ''}'
                                '${item.sourceOriginalText == null ? '' : '\n${item.sourceOriginalText}'}',
                              ),
                              isThreeLine: item.sourceOriginalText != null,
                            ),
                        ],
                      ),
                    ],
                    if (history.hasMore)
                      const Text(
                        'Vista parcial: se muestran las mediciones cargadas.',
                      ),
                    if (history.pageError != null) Text(history.pageError!),
                    if (history.hasMore)
                      OutlinedButton(
                        onPressed: history.loadingMore
                            ? null
                            : () => ref
                                  .read(
                                    bodyWeightHistoryProvider(range).notifier,
                                  )
                                  .loadMore(),
                        child: Text(
                          history.loadingMore
                              ? 'Cargando…'
                              : 'Cargar más mediciones',
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightChart extends StatelessWidget {
  final List<BodyWeight> items;
  const _WeightChart({required this.items});
  @override
  Widget build(BuildContext context) {
    final first = DateTime.parse(items.first.day);
    final spans = [
      for (final w in items)
        DateTime.parse(w.day).difference(first).inDays.toDouble(),
    ];
    final interval = (spans.last / 4).ceil().clamp(1, 36500).toDouble();
    return LineChart(
      LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < items.length; i++)
                FlSpot(spans[i], items[i].pesoCorporalLbs),
            ],
            isCurved: false,
            barWidth: 2,
            dotData: const FlDotData(show: true),
            color: Theme.of(context).colorScheme.primary,
          ),
        ],
        minX: 0,
        maxX: spans.last <= 0 ? 1 : spans.last,
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: interval,
              reservedSize: 32,
              getTitlesWidget: (value, _) {
                final day = first.add(Duration(days: value.round()));
                return Text(
                  '${day.day}/${day.month}\n${day.year}',
                  style: const TextStyle(fontSize: 9),
                );
              },
            ),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 42),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${items[spot.spotIndex].formattedDate}\n${spot.y.toStringAsFixed(2)} lb',
                  const TextStyle(color: Colors.white),
                ),
            ],
          ),
        ),
        borderData: FlBorderData(show: false),
      ),
    );
  }
}
