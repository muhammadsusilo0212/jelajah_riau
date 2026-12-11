import 'package:flutter/material.dart';

import 'models/user_profile.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JelajahRiauApp());
}

class JelajahRiauApp extends StatelessWidget {
  const JelajahRiauApp({
    super.key,
    this.authService,
  });

  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    final service = authService ?? AuthService();

    return MaterialApp(
      title: 'Jelajah Riau',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: _AuthGate(authService: service),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({required this.authService});

  final AuthService authService;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final Future<UserProfile?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.authService.getCurrentUser();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user != null) {
          return MainShell(
            initialUser: user,
            authService: widget.authService,
          );
        }

        return LoginScreen(authService: widget.authService);
      },
    );
  }
}
