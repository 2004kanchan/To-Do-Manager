import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:todomanager/screen/home_screen.dart';
import 'package:todomanager/screen/login_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/task_provider.dart';


void main() {
  runApp(const TaskManagerApp());
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
      ],
      child: MaterialApp(
        title: 'Daily Tasks',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F6BFF)),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4F6BFF),
            brightness: Brightness.dark,
          ),
        ),
        home: const _AuthGate(),
      ),
    );
  }
}

/// Decides whether to show the login screen or the home screen based on
/// current auth state, and restores the signed-in user's tasks on launch.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _tasksLoadedForCurrentUser = false;
  String? _loadedForEmail;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!auth.isAuthenticated) {
      _tasksLoadedForCurrentUser = false;
      _loadedForEmail = null;
      return const LoginScreen();
    }

    // Load tasks for the restored session exactly once per user.
    if (_loadedForEmail != auth.currentUserEmail) {
      _loadedForEmail = auth.currentUserEmail;
      _tasksLoadedForCurrentUser = false;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await context
            .read<TaskProvider>()
            .loadTasksForUser(auth.currentUserEmail!);
        if (mounted) setState(() => _tasksLoadedForCurrentUser = true);
      });
    }

    if (!_tasksLoadedForCurrentUser) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return const HomeScreen();
  }
}
