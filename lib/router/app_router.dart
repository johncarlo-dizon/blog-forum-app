import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/posts/post_list_screen.dart';
import '../screens/posts/post_detail_screen.dart';
import '../screens/posts/post_form_screen.dart';
import '../screens/profile/profile_screen.dart';

// Bridges a ChangeNotifier (our AuthProvider) to something GoRouter
// can listen to, so it re-evaluates redirects whenever auth state changes.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Listenable notifier) {
    notifier.addListener(() {
      notifyListeners();
    });
  }
}

class AppRouter {
  static GoRouter buildRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: GoRouterRefreshStream(authProvider),
      redirect: (context, state) {
        final loggedIn = authProvider.isLoggedIn;
        final loggingInOrRegistering =
            state.matchedLocation == '/login' ||
            state.matchedLocation == '/register';

        // Not logged in and trying to reach a protected route -> go to login
        final protectedRoutes = ['/post/new', '/profile'];
        final isProtected = protectedRoutes.any(
          (route) => state.matchedLocation.startsWith(route),
        );

        if (!loggedIn && isProtected) {
          return '/login';
        }

        // Logged in but sitting on login/register -> send to post list
        if (loggedIn && loggingInOrRegistering) {
          return '/';
        }

        return null; // no redirect needed
      },
      routes: [
        GoRoute(path: '/', builder: (context, state) => const PostListScreen()),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/post/new',
          builder: (context, state) => const PostFormScreen(),
        ),
        GoRoute(
          path: '/post/:id/edit',
          builder: (context, state) {
            final postId = state.pathParameters['id']!;
            return PostFormScreen(postId: postId);
          },
        ),
        GoRoute(
          path: '/post/:id',
          builder: (context, state) {
            final postId = state.pathParameters['id']!;
            return PostDetailScreen(postId: postId);
          },
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    );
  }
}
