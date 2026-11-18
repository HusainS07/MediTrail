import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';
import 'package:meditrial/features/timeline/presentation/measurements_tab.dart';
import 'package:meditrial/features/timeline/presentation/visits_tab.dart';
import 'package:meditrial/models/medical_profile.dart';

class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  String? _selectedProfileId;

  @override
  Widget build(BuildContext context) {
    final profilesAsync = ref.watch(ownedProfilesProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Health timeline'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.medical_services_outlined), text: 'Visits'),
              Tab(
                icon: Icon(Icons.monitor_heart_outlined),
                text: 'Measurements',
              ),
            ],
          ),
        ),
        body: profilesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              Center(child: Text('Could not load profiles: $error')),
          data: (profiles) {
            final activeProfiles = profiles
                .where((profile) => !profile.isArchived)
                .toList();
            if (activeProfiles.isEmpty) {
              return const Center(
                child: Text('Complete your medical profile to start tracking.'),
              );
            }
            MedicalProfile? selectedProfile;
            for (final profile in activeProfiles) {
              if (profile.id == _selectedProfileId) {
                selectedProfile = profile;
                break;
              }
            }
            selectedProfile ??= activeProfiles.firstWhere(
              (profile) => profile.isPrimary,
              orElse: () => activeProfiles.first,
            );

            return Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(
                    selectedProfile.isPrimary
                        ? 'Personal records'
                        : 'Family member records',
                  ),
                  trailing: SizedBox(
                    width: 220,
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedProfile.id,
                      items: activeProfiles
                          .map(
                            (profile) => DropdownMenuItem(
                              value: profile.id,
                              child: Text(
                                profile.isPrimary
                                    ? '${profile.name} (Me)'
                                    : '${profile.name} · ${profile.relationship}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (id) =>
                          setState(() => _selectedProfileId = id),
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      VisitsTab(profileId: selectedProfile.id),
                      MeasurementsTab(profileId: selectedProfile.id),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
