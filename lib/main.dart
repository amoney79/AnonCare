import 'package:flutter/material.dart';
import 'models/app_models.dart';
import 'services/app_state_repository.dart';
import 'screens/welcome_screen.dart';
import 'screens/signup_flow_screen.dart';
import 'screens/therapist_register_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Therapy App',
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
                onGetStarted: () => Navigator.pushNamed(context, '/signup'),
                onRegisterTherapist: () =>
                    Navigator.pushNamed(context, '/therapist-register'),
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