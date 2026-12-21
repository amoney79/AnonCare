import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/app_models.dart';
import 'services/supabase_service.dart';
import 'screens/welcome_screen.dart';
import 'screens/signup_flow_screen.dart';
import 'screens/therapist_auth_screen.dart';
import 'screens/therapist_register_screen.dart';
import 'screens/therapist_portal_screen.dart';
import 'screens/admin_auth_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/therapy_matching_screen.dart';
import 'screens/session_workplace_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');


  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] !,
    publishableKey: dotenv.env['SUPABASE_ANON_KEY'],
  );

  runApp(const TherapyApp());
}

class TherapyApp extends StatefulWidget {
  const TherapyApp({super.key});

  @override
  State<TherapyApp> createState() => _TherapyAppState();
}

class _TherapyAppState extends State<TherapyApp> {
  final SupabaseService _service = SupabaseService();

  @override
  void initState() {
    super.initState();
    _service.loadPlatformSettings();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AnonCare App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(
              builder: (context) => WelcomeScreen(
                onGetStarted: () async {
                  await _service.loadPlatformSettings();
                  if (!context.mounted) return;
                  if (_service.maintenanceMode) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                        Text('Platform is currently under maintenance.'),
                        backgroundColor: Color(0xFFDC2626),
                      ),
                    );
                    return;
                  }
                  if (!_service.allowNewUserSignups) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                        Text('New client signups are currently paused.'),
                        backgroundColor: Color(0xFFD97706),
                      ),
                    );
                    return;
                  }
                  Navigator.pushNamed(context, '/signup');
                },
                onTherapistSignIn: () =>
                    Navigator.pushNamed(context, '/therapist-signin'),
              ),
            );

          case '/signup':
            return MaterialPageRoute(
              builder: (context) => SignupFlowScreen(
                service: _service,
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

          case '/therapist-signin':
            return MaterialPageRoute(
              builder: (context) => TherapistAuthScreen(
                service: _service,
                onSignedIn: (Therapist therapist) {
                  Navigator.pushReplacementNamed(
                    context,
                    '/therapist-portal',
                    arguments: therapist,
                  );
                },
                onNavigateToRegister: () =>
                    Navigator.pushNamed(context, '/therapist-register'),
              ),
            );

          case '/therapist-register':
            return MaterialPageRoute(
              builder: (context) => TherapistRegisterScreen(
                service: _service,
                onRegistered: (Therapist therapist) {
                  Navigator.pushReplacementNamed(
                    context,
                    '/therapist-portal',
                    arguments: therapist,
                  );
                },
              ),
            );

          case '/therapist-portal':
            final therapist = settings.arguments as Therapist;
            return MaterialPageRoute(
              builder: (context) => TherapistPortalScreen(
                therapist: therapist,
                service: _service,
              ),
            );

          case '/admin-signin':
            return MaterialPageRoute(
              builder: (context) => AdminAuthScreen(
                service: _service,
                onAuthenticated: (AdminProfile admin) {
                  Navigator.pushReplacementNamed(
                    context,
                    '/admin',
                    arguments: admin,
                  );
                },
              ),
            );

          case '/admin':
            final admin = settings.arguments as AdminProfile;
            return MaterialPageRoute(
              builder: (context) => AdminScreen(
                adminProfile: admin,
                service: _service,
              ),
            );

          case '/dashboard':
            final profile = settings.arguments as UserProfile;
            return MaterialPageRoute(
              builder: (context) => DashboardScreen(
                userProfile: profile,
                service: _service,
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
                service: _service,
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
                service: _service,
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