import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/models/medical_profile.dart';
import 'package:uuid/uuid.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bloodGroupController = TextEditingController();
  final _genderController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _conditionsController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _dietaryPreferencesController = TextEditingController();
  final _emergencyController = TextEditingController();
  DateTime _dateOfBirth = DateTime(1995, 1, 1);
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _bloodGroupController.dispose();
    _genderController.dispose();
    _allergiesController.dispose();
    _conditionsController.dispose();
    _medicationsController.dispose();
    _dietaryPreferencesController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    setState(() => _isSubmitting = true);

    final profile = MedicalProfile(
      id: const Uuid().v4(),
      ownerUserId: user.uid,
      name: _nameController.text.trim(),
      dateOfBirth: _dateOfBirth,
      gender: _genderController.text.trim().isEmpty
          ? null
          : _genderController.text.trim(),
      bloodGroup: _bloodGroupController.text.trim(),
      height: null,
      weight: null,
      allergies: _allergiesController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      conditions: _conditionsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      medications: _medicationsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      dietaryPreferences: _dietaryPreferencesController.text.trim(),
      emergencyContact: _emergencyController.text.trim().isEmpty
          ? null
          : _emergencyController.text.trim(),
      isPrimary: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      await ref.read(firebaseServiceProvider).saveMedicalProfile(profile);
      if (mounted) {
        context.go('/home');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save profile: $error')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() => _dateOfBirth = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complete your profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Set up your primary medical profile',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter your name.'
                      : null,
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _selectDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date of birth',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    child: Text(
                      '${_dateOfBirth.day}/${_dateOfBirth.month}/${_dateOfBirth.year}',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _genderController,
                  decoration: const InputDecoration(
                    labelText: 'Gender (optional)',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bloodGroupController,
                  decoration: const InputDecoration(labelText: 'Blood group'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter your blood group.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _allergiesController,
                  decoration: const InputDecoration(
                    labelText: 'Known allergies (comma separated)',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _conditionsController,
                  decoration: const InputDecoration(
                    labelText: 'Existing conditions (comma separated)',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _medicationsController,
                  decoration: const InputDecoration(
                    labelText: 'Current medications (comma separated)',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _dietaryPreferencesController,
                  decoration: const InputDecoration(
                    labelText: 'Dietary preferences (optional)',
                    hintText: 'e.g. vegetarian, low sodium',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emergencyController,
                  decoration: const InputDecoration(
                    labelText: 'Emergency contact',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isSubmitting ? null : _saveProfile,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(
                    _isSubmitting ? 'Saving profile...' : 'Save profile',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
