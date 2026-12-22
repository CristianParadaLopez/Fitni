import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/daily_log.dart';
import '../../shared/widgets/slider_1_10.dart';
import '../../shared/widgets/stepper_input.dart';
import 'daily_tracking_providers.dart';
import '../body_weight/body_weight_widgets.dart';

class DailyTrackingScreen extends ConsumerWidget {
  const DailyTrackingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLog = ref.watch(todayDailyLogProvider);
    return asyncLog.when(
      data: (log) => _DailyTrackingForm(log ?? _defaultLog()),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  DailyLog _defaultLog() => DailyLog(
    fecha: DateTime.now(),
    pesoCorporalLbs: 0,
    horasSueno: 7,
    calidadSueno: 5,
    estresGeneral: 5,
    pasosDiarios: 8000,
    motivacion: 5,
    hambreSaciedad: 5,
    proteinaG: 0,
    carbosG: 0,
    grasaG: 0,
  );
}

class _DailyTrackingForm extends ConsumerStatefulWidget {
  final DailyLog log;
  const _DailyTrackingForm(this.log);

  @override
  ConsumerState<_DailyTrackingForm> createState() => _DailyTrackingFormState();
}

class _DailyTrackingFormState extends ConsumerState<_DailyTrackingForm> {
  Timer? _saveTimer;
  late double _pesoCorporalLbs;
  late double _horasSueno;
  late int _calidadSueno;
  late int _estresGeneral;
  late int _pasosDiarios;
  late int _motivacion;
  late int _hambreSaciedad;
  late double _proteinaG;
  late double _carbosG;
  late double _grasaG;

  @override
  void initState() {
    super.initState();
    _initFromLog(widget.log);
  }

  @override
  void didUpdateWidget(_DailyTrackingForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.log.fecha != widget.log.fecha) {
      _initFromLog(widget.log);
    }
  }

  void _initFromLog(DailyLog log) {
    _pesoCorporalLbs = log.pesoCorporalLbs;
    _horasSueno = log.horasSueno;
    _calidadSueno = log.calidadSueno;
    _estresGeneral = log.estresGeneral;
    _pasosDiarios = log.pasosDiarios;
    _motivacion = log.motivacion;
    _hambreSaciedad = log.hambreSaciedad;
    _proteinaG = log.proteinaG;
    _carbosG = log.carbosG;
    _grasaG = log.grasaG;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  DailyLog _buildLog() => DailyLog(
    fecha: DateTime.now(),
    pesoCorporalLbs: _pesoCorporalLbs,
    horasSueno: _horasSueno,
    calidadSueno: _calidadSueno,
    estresGeneral: _estresGeneral,
    pasosDiarios: _pasosDiarios,
    motivacion: _motivacion,
    hambreSaciedad: _hambreSaciedad,
    proteinaG: _proteinaG,
    carbosG: _carbosG,
    grasaG: _grasaG,
  );

  void _save() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) ref.read(saveDailyLogProvider)(_buildLog());
    });
  }

  @override
  Widget build(BuildContext context) {
    final calorias = _proteinaG * 4 + _carbosG * 4 + _grasaG * 9;

    return Scaffold(
      appBar: AppBar(title: const Text('Seguimiento Diario')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const BodyWeightQuickCard(),
          const SizedBox(height: 4),
          StepperInput(
            label: 'Horas de sueño',
            value: _horasSueno,
            step: 0.5,
            min: 0,
            max: 14,
            decimals: 1,
            onChanged: (v) {
              setState(() => _horasSueno = v);
              _save();
            },
          ),
          const SizedBox(height: 4),
          Slider1To10(
            label: 'Calidad del sueño',
            value: _calidadSueno,
            stoplight: StoplightMode.highIsGood,
            onChanged: (v) => setState(() => _calidadSueno = v),
            onChangeEnd: (_) => _save(),
          ),
          const SizedBox(height: 4),
          Slider1To10(
            label: 'Estrés general',
            value: _estresGeneral,
            stoplight: StoplightMode.highIsBad,
            onChanged: (v) => setState(() => _estresGeneral = v),
            onChangeEnd: (_) => _save(),
          ),
          const SizedBox(height: 4),
          StepperInput(
            label: 'Pasos diarios',
            value: _pasosDiarios.toDouble(),
            step: 500,
            min: 0,
            max: 50000,
            decimals: 0,
            onChanged: (v) {
              setState(() => _pasosDiarios = v.round());
              _save();
            },
          ),
          const SizedBox(height: 4),
          Slider1To10(
            label: 'Motivación',
            value: _motivacion,
            stoplight: StoplightMode.highIsGood,
            onChanged: (v) => setState(() => _motivacion = v),
            onChangeEnd: (_) => _save(),
          ),
          const SizedBox(height: 4),
          Slider1To10(
            label: 'Hambre / Saciedad',
            value: _hambreSaciedad,
            onChanged: (v) => setState(() => _hambreSaciedad = v),
            onChangeEnd: (_) => _save(),
          ),
          const SizedBox(height: 16),
          Text('Macros', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          StepperInput(
            label: 'Proteína',
            suffix: ' g',
            value: _proteinaG,
            step: 5,
            min: 0,
            max: 500,
            decimals: 0,
            onChanged: (v) {
              setState(() => _proteinaG = v);
              _save();
            },
          ),
          const SizedBox(height: 4),
          StepperInput(
            label: 'Carbohidratos',
            suffix: ' g',
            value: _carbosG,
            step: 5,
            min: 0,
            max: 500,
            decimals: 0,
            onChanged: (v) {
              setState(() => _carbosG = v);
              _save();
            },
          ),
          const SizedBox(height: 4),
          StepperInput(
            label: 'Grasas',
            suffix: ' g',
            value: _grasaG,
            step: 5,
            min: 0,
            max: 200,
            decimals: 0,
            onChanged: (v) {
              setState(() => _grasaG = v);
              _save();
            },
          ),
          const SizedBox(height: 12),
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Calorías totales',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${calorias.toStringAsFixed(0)} kcal',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
