import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:meditrial/core/theme/app_theme.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';
import 'package:meditrial/features/records/application/supabase_medical_vault_service.dart';
import 'package:meditrial/features/timeline/application/health_records_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onQuickUpload,
    required this.onDoctorShare,
  });

  final VoidCallback onQuickUpload;
  final VoidCallback onDoctorShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.asData?.value;
    final greetingName = profile?.name ?? 'Patient';
    final completion = profile?.completionPercentage ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Hello, $greetingName',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Active profile: ${profile?.name ?? 'Primary patient record'}',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.task_alt_rounded, color: Colors.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Profile completion',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text('$completion% complete'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onQuickUpload,
                    icon: const Icon(Icons.upload_file_rounded),
                    label: const Text('Quick upload'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDoctorShare,
                    icon: const Icon(Icons.link_rounded),
                    label: const Text('Doctor share'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionHeader(title: 'Recent documents'),
            const SizedBox(height: 12),
            if (profile == null)
              const _EmptyTile(
                message: 'Complete your profile to view records.',
              )
            else if (ref.watch(supabaseMedicalVaultServiceProvider) == null)
              const _EmptyTile(
                message: 'Set up the private cloud vault to view records.',
              )
            else
              ref
                  .watch(medicalDocumentsProvider(profile.id))
                  .when(
                    loading: () => const _LoadingTile(),
                    error: (error, _) =>
                        _EmptyTile(message: 'Could not load documents: $error'),
                    data: (documents) => documents.isEmpty
                        ? const _EmptyTile(
                            message: 'No medical documents uploaded yet.',
                          )
                        : Column(
                            children: documents
                                .take(2)
                                .map(
                                  (document) => _InfoTile(
                                    title: document.title,
                                    subtitle:
                                        '${document.category} · ${DateFormat.yMMMd().format(document.uploadedAt)}',
                                  ),
                                )
                                .toList(),
                          ),
                  ),
            const SizedBox(height: 20),
            const _SectionHeader(title: 'Latest health measurements'),
            const SizedBox(height: 12),
            if (profile == null)
              const _EmptyTile(
                message: 'Complete your profile to view measurements.',
              )
            else
              ref
                  .watch(measurementsProvider(profile.id))
                  .when(
                    loading: () => const _LoadingTile(),
                    error: (error, _) => _EmptyTile(
                      message: 'Could not load measurements: $error',
                    ),
                    data: (measurements) => measurements.isEmpty
                        ? const _EmptyTile(
                            message: 'No health measurements recorded yet.',
                          )
                        : Column(
                            children: measurements
                                .take(2)
                                .map(
                                  (measurement) => _InfoTile(
                                    title: measurement.label,
                                    subtitle:
                                        '${measurement.formattedValue} · ${DateFormat.yMMMd().format(measurement.recordedAt)}',
                                  ),
                                )
                                .toList(),
                          ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTile extends StatelessWidget {
  const _EmptyTile({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        message,
        style: const TextStyle(color: AppTheme.textSecondary),
      ),
    );
  }
}

class _LoadingTile extends StatelessWidget {
  const _LoadingTile();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: LinearProgressIndicator(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppTheme.primaryNavy,
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: AppTheme.primaryNavy,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
