import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';
import 'package:meditrial/models/medical_profile.dart';
import 'package:uuid/uuid.dart';

class FamilyProfilesScreen extends ConsumerWidget {
  const FamilyProfilesScreen({super.key});

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref, [
    MedicalProfile? existing,
  ]) async {
    final profile = await showDialog<MedicalProfile>(
      context: context,
      builder: (_) => _FamilyProfileDialog(profile: existing),
    );
    if (profile == null) {
      return;
    }
    try {
      await ref.read(firebaseServiceProvider).saveFamilyProfile(profile);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save family profile: $error')),
        );
      }
    }
  }

  Future<void> _archiveProfile(
    BuildContext context,
    WidgetRef ref,
    MedicalProfile profile,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive family profile?'),
        content: Text(
          '${profile.name} will be hidden from active records. Existing visits and measurements will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await ref.read(firebaseServiceProvider).archiveFamilyProfile(profile.id);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not archive profile: $error')),
        );
      }
    }
  }

  Future<void> _restoreProfile(
    BuildContext context,
    WidgetRef ref,
    MedicalProfile profile,
  ) async {
    try {
      await ref.read(firebaseServiceProvider).restoreFamilyProfile(profile.id);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not restore profile: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(ownedProfilesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Family profiles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editProfile(context, ref),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add family member'),
      ),
      body: profilesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load family profiles: $error')),
        data: (profiles) {
          final familyProfiles = profiles.where(
            (profile) => !profile.isPrimary,
          );
          final active = familyProfiles
              .where((profile) => !profile.isArchived)
              .toList();
          final archived = familyProfiles
              .where((profile) => profile.isArchived)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              const Text(
                'Manage health profiles for family members under your account. Their records remain private to your account.',
              ),
              const SizedBox(height: 12),
              if (active.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No family profiles yet. Add one to get started.',
                    ),
                  ),
                ),
              ...active.map(
                (profile) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline_rounded),
                    ),
                    title: Text(profile.name),
                    subtitle: Text(
                      [
                        profile.relationship ?? 'Family member',
                        if (profile.age != null) 'Age ${profile.age}',
                        if (profile.bloodGroup.isNotEmpty) profile.bloodGroup,
                      ].join(' · '),
                    ),
                    isThreeLine: false,
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'edit') {
                          _editProfile(context, ref, profile);
                        } else {
                          _archiveProfile(context, ref, profile);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'archive', child: Text('Archive')),
                      ],
                    ),
                  ),
                ),
              ),
              if (archived.isNotEmpty)
                ExpansionTile(
                  title: Text('Archived (${archived.length})'),
                  children: archived
                      .map(
                        (profile) => ListTile(
                          title: Text(profile.name),
                          subtitle: Text(
                            profile.relationship ?? 'Family member',
                          ),
                          trailing: TextButton(
                            onPressed: () =>
                                _restoreProfile(context, ref, profile),
                            child: const Text('Restore'),
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FamilyProfileDialog extends StatefulWidget {
  const _FamilyProfileDialog({this.profile});

  final MedicalProfile? profile;

  @override
  State<_FamilyProfileDialog> createState() => _FamilyProfileDialogState();
}

class _FamilyProfileDialogState extends State<_FamilyProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _relationshipController;
  late final TextEditingController _genderController;
  late final TextEditingController _bloodGroupController;
  late final TextEditingController _allergiesController;
  late final TextEditingController _conditionsController;
  late final TextEditingController _medicationsController;
  late final TextEditingController _dietaryPreferencesController;
  DateTime? _dateOfBirth;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    _relationshipController = TextEditingController(
      text: profile?.relationship ?? '',
    );
    _genderController = TextEditingController(text: profile?.gender ?? '');
    _bloodGroupController = TextEditingController(
      text: profile?.bloodGroup ?? '',
    );
    _allergiesController = TextEditingController(
      text: profile?.allergies.join(', ') ?? '',
    );
    _conditionsController = TextEditingController(
      text: profile?.conditions.join(', ') ?? '',
    );
    _medicationsController = TextEditingController(
      text: profile?.medications.join(', ') ?? '',
    );
    _dietaryPreferencesController = TextEditingController(
      text: profile?.dietaryPreferences ?? '',
    );
    _dateOfBirth = profile?.dateOfBirth;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationshipController.dispose();
    _genderController.dispose();
    _bloodGroupController.dispose();
    _allergiesController.dispose();
    _conditionsController.dispose();
    _medicationsController.dispose();
    _dietaryPreferencesController.dispose();
    super.dispose();
  }

  List<String> _parseList(String value) => value
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date != null) {
      setState(() => _dateOfBirth = date);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }
    final old = widget.profile;
    Navigator.pop(
      context,
      MedicalProfile(
        id: old?.id ?? const Uuid().v4(),
        ownerUserId: old?.ownerUserId ?? user.uid,
        name: _nameController.text.trim(),
        relationship: _relationshipController.text.trim(),
        dateOfBirth: _dateOfBirth,
        gender: _genderController.text.trim().isEmpty
            ? null
            : _genderController.text.trim(),
        bloodGroup: _bloodGroupController.text.trim(),
        allergies: _parseList(_allergiesController.text),
        conditions: _parseList(_conditionsController.text),
        medications: _parseList(_medicationsController.text),
        dietaryPreferences: _dietaryPreferencesController.text.trim(),
        isPrimary: false,
        isArchived: false,
        createdAt: old?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.profile == null ? 'Add family member' : 'Edit profile',
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name.'
                      : null,
                ),
                TextFormField(
                  controller: _relationshipController,
                  decoration: const InputDecoration(
                    labelText: 'Relationship (e.g. mother)',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter the relationship.'
                      : null,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date of birth (optional)'),
                  subtitle: Text(
                    _dateOfBirth == null
                        ? 'Not recorded'
                        : MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(_dateOfBirth!),
                  ),
                  trailing: IconButton(
                    onPressed: _chooseDate,
                    icon: const Icon(Icons.calendar_month_rounded),
                  ),
                ),
                TextFormField(
                  controller: _genderController,
                  decoration: const InputDecoration(
                    labelText: 'Gender (optional)',
                  ),
                ),
                TextFormField(
                  controller: _bloodGroupController,
                  decoration: const InputDecoration(
                    labelText: 'Blood group (optional)',
                  ),
                ),
                TextFormField(
                  controller: _allergiesController,
                  decoration: const InputDecoration(
                    labelText: 'Allergies (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _conditionsController,
                  decoration: const InputDecoration(
                    labelText: 'Conditions (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _medicationsController,
                  decoration: const InputDecoration(
                    labelText: 'Medications (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _dietaryPreferencesController,
                  decoration: const InputDecoration(
                    labelText: 'Dietary preferences (optional)',
                    hintText: 'e.g. vegetarian, low sodium',
                  ),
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
