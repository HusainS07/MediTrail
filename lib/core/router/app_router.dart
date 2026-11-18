import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meditrial/core/services/firebase_service.dart';
import 'package:meditrial/features/ai/presentation/ai_screen.dart';
import 'package:meditrial/features/auth/presentation/login_screen.dart';
import 'package:meditrial/features/auth/presentation/register_screen.dart';
import 'package:meditrial/features/home/presentation/main_shell.dart';
import 'package:meditrial/features/onboarding/presentation/profile_setup_screen.dart';

final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(firebaseServiceProvider).authStateChanges,
);

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) async {
      final user = authState.asData?.value;
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (user == null && !isAuthRoute) {
        return '/login';
      }

      if (user != null && isAuthRoute) {
        final profile = await ref
            .read(firebaseServiceProvider)
            .fetchCurrentMedicalProfile();
        return profile == null ? '/onboarding' : '/home';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const MainShell()),
      GoRoute(path: '/ai', builder: (context, state) => const AIScreen()),
    ],
  );
});
