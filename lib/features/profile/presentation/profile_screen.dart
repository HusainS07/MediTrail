import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/core/theme/app_theme.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';
import 'package:meditrial/features/profile/presentation/family_profiles_screen.dart';
import 'package:meditrial/models/medical_profile.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Sign out?'),
                  content: const Text('You can sign in again at any time.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              );
              if (confirmed != true || !context.mounted) {
                return;
              }
              try {
                await ref.read(firebaseServiceProvider).signOut();
                if (context.mounted) {
                  context.go('/login');
                }
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not sign out: $error')),
                  );
                }
              }
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundColor: AppTheme.primaryNavy,
              child: Icon(Icons.person_rounded, size: 42, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              profile?.name ?? 'Patient profile',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Age: ${profile?.age ?? 'Not recorded'} • Blood group: ${profile?.bloodGroup.isNotEmpty == true ? profile!.bloodGroup : 'Not set'}',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),
            _ProfileSection(
              title: 'Allergies',
              value: profile?.allergies.isNotEmpty == true
                  ? profile!.allergies.join(', ')
                  : 'Not recorded',
            ),
            _ProfileSection(
              title: 'Existing conditions',
              value: profile?.conditions.isNotEmpty == true
                  ? profile!.conditions.join(', ')
                  : 'No conditions recorded',
            ),
            _ProfileSection(
              title: 'Current medications',
              value: profile?.medications.isNotEmpty == true
                  ? profile!.medications.join(', ')
                  : 'No medications recorded',
            ),
            _ProfileSection(
              title: 'Dietary preferences',
              value: profile?.dietaryPreferences.trim().isNotEmpty == true
                  ? profile!.dietaryPreferences
                  : 'Not recorded',
            ),
            _ProfileSection(
              title: 'Emergency contact',
              value: profile?.emergencyContact ?? 'Not recorded',
            ),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FamilyProfilesScreen(),
                ),
              ),
              icon: const Icon(Icons.family_restroom_rounded),
              label: const Text('Manage family profiles'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: profile == null
                  ? null
                  : () async {
                      final updated = await showDialog<MedicalProfile>(
                        context: context,
                        builder: (_) => _PrimaryProfileEditor(profile: profile),
                      );
                      if (updated == null) {
                        return;
                      }
                      try {
                        await ref
                            .read(firebaseServiceProvider)
                            .saveMedicalProfile(updated);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Could not update profile: $error'),
                            ),
                          );
                        }
                      }
                    },
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Edit profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryProfileEditor extends StatefulWidget {
  const _PrimaryProfileEditor({required this.profile});

  final MedicalProfile profile;

  @override
  State<_PrimaryProfileEditor> createState() => _PrimaryProfileEditorState();
}

class _PrimaryProfileEditorState extends State<_PrimaryProfileEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _gender;
  late final TextEditingController _bloodGroup;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _allergies;
  late final TextEditingController _conditions;
  late final TextEditingController _medications;
  late final TextEditingController _dietaryPreferences;
  late final TextEditingController _emergencyContact;
  late DateTime _dateOfBirth;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _name = TextEditingController(text: profile.name);
    _gender = TextEditingController(text: profile.gender ?? '');
    _bloodGroup = TextEditingController(text: profile.bloodGroup);
    _height = TextEditingController(text: profile.height?.toString() ?? '');
    _weight = TextEditingController(text: profile.weight?.toString() ?? '');
    _allergies = TextEditingController(text: profile.allergies.join(', '));
    _conditions = TextEditingController(text: profile.conditions.join(', '));
    _medications = TextEditingController(text: profile.medications.join(', '));
    _dietaryPreferences = TextEditingController(
      text: profile.dietaryPreferences,
    );
    _emergencyContact = TextEditingController(
      text: profile.emergencyContact ?? '',
    );
    _dateOfBirth = profile.dateOfBirth ?? DateTime(1995);
  }

  @override
  void dispose() {
    _name.dispose();
    _gender.dispose();
    _bloodGroup.dispose();
    _height.dispose();
    _weight.dispose();
    _allergies.dispose();
    _conditions.dispose();
    _medications.dispose();
    _dietaryPreferences.dispose();
    _emergencyContact.dispose();
    super.dispose();
  }

  List<String> _parseList(String value) => value
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  String? _validateOptionalMeasurement(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final number = double.tryParse(value.trim());
    if (number == null || number <= 0) {
      return 'Enter a valid $label.';
    }
    return null;
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() => _dateOfBirth = date);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.pop(
      context,
      widget.profile.copyWith(
        name: _name.text.trim(),
        dateOfBirth: _dateOfBirth,
        gender: _gender.text.trim(),
        bloodGroup: _bloodGroup.text.trim(),
        height: double.tryParse(_height.text.trim()) ?? widget.profile.height,
        weight: double.tryParse(_weight.text.trim()) ?? widget.profile.weight,
        allergies: _parseList(_allergies.text),
        conditions: _parseList(_conditions.text),
        medications: _parseList(_medications.text),
        dietaryPreferences: _dietaryPreferences.text.trim(),
        emergencyContact: _emergencyContact.text.trim(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name.'
                      : null,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date of birth'),
                  subtitle: Text(
                    MaterialLocalizations.of(
                      context,
                    ).formatMediumDate(_dateOfBirth),
                  ),
                  trailing: IconButton(
                    onPressed: _selectDate,
                    icon: const Icon(Icons.calendar_month_rounded),
                  ),
                ),
                TextFormField(
                  controller: _gender,
                  decoration: const InputDecoration(
                    labelText: 'Gender (optional)',
                  ),
                ),
                TextFormField(
                  controller: _bloodGroup,
                  decoration: const InputDecoration(labelText: 'Blood group'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a blood group.'
                      : null,
                ),
                TextFormField(
                  controller: _height,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Height in cm (optional)',
                  ),
                  validator: (value) =>
                      _validateOptionalMeasurement(value, 'height'),
                ),
                TextFormField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Weight in kg (optional)',
                  ),
                  validator: (value) =>
                      _validateOptionalMeasurement(value, 'weight'),
                ),
                TextFormField(
                  controller: _allergies,
                  decoration: const InputDecoration(
                    labelText: 'Allergies (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _conditions,
                  decoration: const InputDecoration(
                    labelText: 'Conditions (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _medications,
                  decoration: const InputDecoration(
                    labelText: 'Medications (comma separated)',
                  ),
                ),
                TextFormField(
                  controller: _dietaryPreferences,
                  decoration: const InputDecoration(
                    labelText: 'Dietary preferences',
                    hintText: 'e.g. vegetarian, low sodium',
                  ),
                ),
                TextFormField(
                  controller: _emergencyContact,
                  decoration: const InputDecoration(
                    labelText: 'Emergency contact (optional)',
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

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}
