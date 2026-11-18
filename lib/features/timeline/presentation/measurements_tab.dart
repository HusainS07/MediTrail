import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/features/timeline/application/health_records_controller.dart';
import 'package:meditrial/models/health_measurement.dart';
import 'package:uuid/uuid.dart';

class MeasurementsTab extends ConsumerWidget {
  const MeasurementsTab({required this.profileId, super.key});

  final String profileId;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    HealthMeasurement? measurement,
  ]) async {
    final result = await showDialog<HealthMeasurement>(
      context: context,
      builder: (_) => _MeasurementDialog(measurement: measurement),
    );
    if (result == null) return;
    try {
      await ref
          .read(firebaseServiceProvider)
          .saveMeasurement(profileId, result);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save measurement: $error')),
        );
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    HealthMeasurement measurement,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete measurement?'),
        content: const Text(
          'This measurement will be removed from the profile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(firebaseServiceProvider)
          .deleteMeasurement(profileId, measurement.id);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete measurement: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final measurementsAsync = ref.watch(measurementsProvider(profileId));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add measurement'),
      ),
      body: measurementsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load measurements: $error')),
        data: (measurements) {
          if (measurements.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No measurements recorded yet. Add a blood pressure, glucose, weight, heart rate, or HbA1c reading.',
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
            itemCount: measurements.length,
            itemBuilder: (context, index) {
              final measurement = measurements[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.monitor_heart_outlined),
                  ),
                  title: Text(
                    '${measurement.label}: ${measurement.formattedValue}',
                  ),
                  subtitle: Text(
                    [
                      MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(measurement.recordedAt),
                      if (measurement.notes.isNotEmpty) measurement.notes,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') {
                        _edit(context, ref, measurement);
                      } else {
                        _delete(context, ref, measurement);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MeasurementDialog extends StatefulWidget {
  const _MeasurementDialog({this.measurement});

  final HealthMeasurement? measurement;

  @override
  State<_MeasurementDialog> createState() => _MeasurementDialogState();
}

class _MeasurementDialogState extends State<_MeasurementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _value;
  late final TextEditingController _secondaryValue;
  late final TextEditingController _notes;
  late String _type;
  late DateTime _date;

  bool get _isBloodPressure => _type == HealthMeasurement.bloodPressure;

  String get _unit => switch (_type) {
    HealthMeasurement.bloodPressure => 'mmHg',
    HealthMeasurement.bloodGlucose => 'mg/dL',
    HealthMeasurement.weight => 'kg',
    HealthMeasurement.heartRate => 'bpm',
    HealthMeasurement.hba1c => '%',
    _ => '',
  };

  String _typeLabel(String type) => switch (type) {
    HealthMeasurement.bloodPressure => 'Blood pressure',
    HealthMeasurement.bloodGlucose => 'Blood glucose',
    HealthMeasurement.weight => 'Weight',
    HealthMeasurement.heartRate => 'Heart rate',
    HealthMeasurement.hba1c => 'HbA1c',
    _ => type,
  };

  @override
  void initState() {
    super.initState();
    final measurement = widget.measurement;
    _type = measurement?.type ?? HealthMeasurement.bloodPressure;
    _value = TextEditingController(text: measurement?.value.toString() ?? '');
    _secondaryValue = TextEditingController(
      text: measurement?.secondaryValue?.toString() ?? '',
    );
    _notes = TextEditingController(text: measurement?.notes ?? '');
    _date = measurement?.recordedAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _value.dispose();
    _secondaryValue.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (date != null) setState(() => _date = date);
  }

  String? _validateNumber(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null || !number.isFinite || number <= 0) {
      return 'Enter a number greater than zero.';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      HealthMeasurement(
        id: widget.measurement?.id ?? const Uuid().v4(),
        type: _type,
        value: double.parse(_value.text.trim()),
        secondaryValue: _isBloodPressure
            ? double.parse(_secondaryValue.text.trim())
            : null,
        unit: _unit,
        recordedAt: _date,
        notes: _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allowDecimal =
        _type == HealthMeasurement.weight ||
        _type == HealthMeasurement.bloodGlucose ||
        _type == HealthMeasurement.hba1c;
    final inputFormatters = allowDecimal
        ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
        : [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: Text(
        widget.measurement == null ? 'Add measurement' : 'Edit measurement',
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Measurement'),
                  items: HealthMeasurement.types
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(_typeLabel(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (type) {
                    if (type != null) {
                      setState(() {
                        _type = type;
                        _value.clear();
                        _secondaryValue.clear();
                      });
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Recorded date'),
                  subtitle: Text(
                    MaterialLocalizations.of(context).formatMediumDate(_date),
                  ),
                  trailing: IconButton(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month_rounded),
                  ),
                ),
                TextFormField(
                  controller: _value,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: allowDecimal,
                  ),
                  inputFormatters: inputFormatters,
                  decoration: InputDecoration(
                    labelText: _isBloodPressure ? 'Systolic' : 'Value',
                    suffixText: _unit,
                  ),
                  validator: _validateNumber,
                ),
                if (_isBloodPressure)
                  TextFormField(
                    controller: _secondaryValue,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Diastolic',
                      suffixText: _unit,
                    ),
                    validator: _validateNumber,
                  ),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
