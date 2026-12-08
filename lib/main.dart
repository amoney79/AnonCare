import 'package:flutter/material.dart';
import 'models/app_models.dart';
import 'services/app_state_repository.dart';
import 'screens/welcome_screen.dart';
import 'screens/signup_flow_screen.dart';
import 'screens/therapist_register_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/admin_login_dialog.dart';
import 'screens/dashboard_screen.dart';
import 'screens/therapy_matching_screen.dart';
import 'screens/session_workplace_screen.dart';

void main() {
  runApp(const TherapyApp());
}

class TherapyApp extends StatefulWidget {
  const TherapyApp({super.key});

  @override
  State<TherapyApp> createState() => _TherapyAppState();
}

class _TherapyAppState extends State<TherapyApp> {
  final AppStateRepository _appState = AppStateRepository();

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  void _handleClientEntry(BuildContext context) {
    if (_appState.maintenanceMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Platform is currently in maintenance lockdown by Moderators.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }
    if (!_appState.allowNewUserSignups) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New client signups are currently paused by Moderators.'),
          backgroundColor: Color(0xFFD97706),
        ),
      );
      return;
    }
    Navigator.pushNamed(context, '/signup');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AnonCare - Anonymous Therapy Platform',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        fontFamily: 'Inter',
      ),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(
              builder: (context) => WelcomeScreen(
                onGetStarted: () => _handleClientEntry(context),
                onRegisterTherapist: () =>
                    Navigator.pushNamed(context, '/therapist-register'),
                onOpenAdmin: () {
                  if (_appState.isAdminLoggedIn) {
                    Navigator.pushNamed(context, '/admin');
                  } else {
                    showAdminLoginDialog(
                      context,
                      _appState,
                      () => Navigator.pushNamed(context, '/admin'),
                    );
                  }
                },
              ),
            );

          case '/signup':
            return MaterialPageRoute(
              builder: (context) => SignupFlowScreen(
                onComplete: (UserProfile profile) {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/dashboard',
                        (route) => false,
                    arguments: profile,
                  );
                },
              ),
            );

          case '/therapist-register':
            return MaterialPageRoute(
              builder: (context) => TherapistRegisterScreen(
                repository: _appState,
                onRegistered: () => Navigator.pop(context),
              ),
            );

          case '/admin':
            return MaterialPageRoute(
              builder: (context) => AdminScreen(repository: _appState),
            );

          case '/dashboard':
            final profile = settings.arguments as UserProfile;
            return MaterialPageRoute(
              builder: (context) => DashboardScreen(
                userProfile: profile,
                repository: _appState,
                onSelectTherapy: (String therapyId) {
                  Navigator.pushNamed(
                    context,
                    '/matching',
                    arguments: {
                      'profile': profile,
                      'therapyType': therapyId,
                    },
                  );
                },
              ),
            );

          case '/matching':
            final args = settings.arguments as Map<String, dynamic>;
            final profile = args['profile'] as UserProfile;
            final therapyType = args['therapyType'] as String;
            return MaterialPageRoute(
              builder: (context) => TherapyMatchingScreen(
                userProfile: profile,
                therapyType: therapyType,
                repository: _appState,
                onBack: () => Navigator.pop(context),
                onStartSession: ({
                  Therapist? therapist,
                  PeerGroup? peerGroup,
                  String sessionFormat = 'chat',
                }) {
                  Navigator.pushNamed(
                    context,
                    '/session',
                    arguments: {
                      'profile': profile,
                      'therapyType': therapyType,
                      'therapist': therapist,
                      'peerGroup': peerGroup,
                      'sessionFormat': sessionFormat,
                    },
                  );
                },
              ),
            );

          case '/session':
            final args = settings.arguments as Map<String, dynamic>;
            final profile = args['profile'] as UserProfile;
            final therapyType = args['therapyType'] as String;
            final therapist = args['therapist'] as Therapist?;
            final peerGroup = args['peerGroup'] as PeerGroup?;
            final sessionFormat = args['sessionFormat'] as String? ?? 'chat';
            return MaterialPageRoute(
              builder: (context) => SessionWorkspaceScreen(
                userProfile: profile,
                therapyType: therapyType,
                therapist: therapist,
                peerGroup: peerGroup,
                sessionFormat: sessionFormat,
                repository: _appState,
                onEndSession: () {
                  Navigator.popUntil(
                    context,
                    ModalRoute.withName('/dashboard'),
                  );
                },
              ),
            );

          default:
            return null;
        }
      },
    );
  }
}
