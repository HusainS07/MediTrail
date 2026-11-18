import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/features/timeline/application/health_records_controller.dart';
import 'package:meditrial/models/medical_visit.dart';
import 'package:uuid/uuid.dart';

class VisitsTab extends ConsumerWidget {
  const VisitsTab({required this.profileId, super.key});

  final String profileId;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    MedicalVisit? visit,
  ]) async {
    final result = await showDialog<MedicalVisit>(
      context: context,
      builder: (_) => _VisitDialog(visit: visit),
    );
    if (result == null) return;
    try {
      await ref.read(firebaseServiceProvider).saveVisit(profileId, result);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save visit: $error')));
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    MedicalVisit visit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete visit?'),
        content: const Text('This removes the visit from this profile.'),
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
      await ref.read(firebaseServiceProvider).deleteVisit(profileId, visit.id);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete visit: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitsAsync = ref.watch(visitsProvider(profileId));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add visit'),
      ),
      body: visitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load visits: $error')),
        data: (visits) {
          if (visits.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No visits recorded yet. Add a consultation or follow-up.',
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
            itemCount: visits.length,
            itemBuilder: (context, index) {
              final visit = visits[index];
              final date = MaterialLocalizations.of(
                context,
              ).formatMediumDate(visit.consultationDate);
              final subtitle = [
                date,
                if (visit.doctorName.isNotEmpty) visit.doctorName,
                if (visit.facilityName.isNotEmpty) visit.facilityName,
              ].join(' · ');
              return Card(
                child: ExpansionTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.medical_services_outlined),
                  ),
                  title: Text(
                    visit.reasonForVisit.isEmpty
                        ? 'Medical visit'
                        : visit.reasonForVisit,
                  ),
                  subtitle: Text(subtitle),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    if (visit.diagnosis.isNotEmpty)
                      _VisitDetail(label: 'Diagnosis', value: visit.diagnosis),
                    if (visit.prescribedMedications.isNotEmpty)
                      _VisitDetail(
                        label: 'Medications',
                        value: visit.prescribedMedications.join(', '),
                      ),
                    if (visit.doctorNotes.isNotEmpty)
                      _VisitDetail(label: 'Notes', value: visit.doctorNotes),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _edit(context, ref, visit),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit'),
                        ),
                        TextButton.icon(
                          onPressed: () => _delete(context, ref, visit),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _VisitDetail extends StatelessWidget {
  const _VisitDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text('$label: $value'),
    ),
  );
}

class _VisitDialog extends StatefulWidget {
  const _VisitDialog({this.visit});

  final MedicalVisit? visit;

  @override
  State<_VisitDialog> createState() => _VisitDialogState();
}

class _VisitDialogState extends State<_VisitDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _reason;
  late final TextEditingController _doctor;
  late final TextEditingController _facility;
  late final TextEditingController _diagnosis;
  late final TextEditingController _medications;
  late final TextEditingController _notes;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final visit = widget.visit;
    _reason = TextEditingController(text: visit?.reasonForVisit ?? '');
    _doctor = TextEditingController(text: visit?.doctorName ?? '');
    _facility = TextEditingController(text: visit?.facilityName ?? '');
    _diagnosis = TextEditingController(text: visit?.diagnosis ?? '');
    _medications = TextEditingController(
      text: visit?.prescribedMedications.join(', ') ?? '',
    );
    _notes = TextEditingController(text: visit?.doctorNotes ?? '');
    _date = visit?.consultationDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _reason.dispose();
    _doctor.dispose();
    _facility.dispose();
    _diagnosis.dispose();
    _medications.dispose();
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

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      MedicalVisit(
        id: widget.visit?.id ?? const Uuid().v4(),
        consultationDate: _date,
        doctorName: _doctor.text.trim(),
        facilityName: _facility.text.trim(),
        reasonForVisit: _reason.text.trim(),
        diagnosis: _diagnosis.text.trim(),
        prescribedMedications: _medications.text
            .split(',')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
        doctorNotes: _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.visit == null ? 'Add visit' : 'Edit visit'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Visit date'),
                  subtitle: Text(
                    MaterialLocalizations.of(context).formatMediumDate(_date),
                  ),
                  trailing: IconButton(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month_rounded),
                  ),
                ),
                TextFormField(
                  controller: _reason,
                  decoration: const InputDecoration(
                    labelText: 'Reason / visit title',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a visit reason.'
                      : null,
                ),
                TextFormField(
                  controller: _doctor,
                  decoration: const InputDecoration(
                    labelText: 'Doctor (optional)',
                  ),
                ),
                TextFormField(
                  controller: _facility,
                  decoration: const InputDecoration(
                    labelText: 'Clinic / facility (optional)',
                  ),
                ),
                TextFormField(
                  controller: _diagnosis,
                  decoration: const InputDecoration(
                    labelText: 'Diagnosis / outcome (optional)',
                  ),
                ),
                TextFormField(
                  controller: _medications,
                  decoration: const InputDecoration(
                    labelText: 'Medications prescribed (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 3,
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
