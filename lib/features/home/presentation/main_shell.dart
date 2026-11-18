import 'package:flutter/material.dart';
import 'package:meditrial/features/ai/presentation/ai_screen.dart';
import 'package:meditrial/features/home/presentation/home_screen.dart';
import 'package:meditrial/features/profile/presentation/profile_screen.dart';
import 'package:meditrial/features/records/presentation/records_screen.dart';
import 'package:meditrial/features/timeline/presentation/timeline_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  final _recordsKey = GlobalKey<RecordsScreenState>();

  late final List<Widget> _screens = [
    HomeScreen(
      onQuickUpload: () => _recordsKey.currentState?.openUploadSheet(),
      onDoctorShare: () => _recordsKey.currentState?.openDoctorShareFlow(),
    ),
    RecordsScreen(key: _recordsKey),
    TimelineScreen(),
    AIScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) {
          setState(() => _selectedIndex = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'My Records',
          ),
          NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline_rounded),
            label: 'Timeline',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy_rounded),
            label: 'MediTrail AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
