import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/app_models.dart';
import 'services/app_settings.dart';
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
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_ANON_KEY'],
  );

  final appSettings = AppSettings();
  await appSettings.load();

  runApp(TherapyApp(settings: appSettings));
}

class TherapyApp extends StatefulWidget {
  final AppSettings settings;

  const TherapyApp({super.key, required this.settings});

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

  Route<dynamic> _fallbackWelcomeRoute() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: '/'),
      builder: (context) => WelcomeScreen(
        onGetStarted: () async {
          await _service.loadPlatformSettings();
          if (!context.mounted) return;
          if (_service.maintenanceMode) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Platform is currently under maintenance.'),
                backgroundColor: Color(0xFFDC2626),
              ),
            );
            return;
          }
          if (!_service.allowNewUserSignups) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('New client signups are currently paused.'),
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
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        final activeFont = s.fontFamily == 'System' ? null : s.fontFamily;

        final lightTheme = ThemeData(
          useMaterial3: true,
          fontFamily: activeFont,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4F46E5),
            surface: const Color(0xFFF8FAFC),
          ),
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        );

        final darkTheme = ThemeData(
          useMaterial3: true,
          fontFamily: activeFont,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4F46E5),
            brightness: Brightness.dark,
          ),
        );

        return MaterialApp(
          title: 'AnonCare App',
          debugShowCheckedModeBanner: false,
          themeMode: s.themeMode,
          theme: lightTheme,
          darkTheme: darkTheme,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(s.textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          initialRoute: '/',
          onGenerateRoute: (routeSettings) {
            final args = routeSettings.arguments;
            switch (routeSettings.name) {
              case '/':
                return _fallbackWelcomeRoute();

              case '/signup':
                return MaterialPageRoute(
                  settings: routeSettings,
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
                  settings: routeSettings,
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
                  settings: routeSettings,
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
                if (args is! Therapist) return _fallbackWelcomeRoute();
                return MaterialPageRoute(
                  settings: routeSettings,
                  builder: (context) => TherapistPortalScreen(
                    therapist: args,
                    service: _service,
                  ),
                );

              case '/admin-signin':
                return MaterialPageRoute(
                  settings: routeSettings,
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
                if (args is! AdminProfile) return _fallbackWelcomeRoute();
                return MaterialPageRoute(
                  settings: routeSettings,
                  builder: (context) => AdminScreen(
                    adminProfile: args,
                    service: _service,
                  ),
                );

              case '/dashboard':
                if (args is! UserProfile) return _fallbackWelcomeRoute();
                return MaterialPageRoute(
                  settings: routeSettings,
                  builder: (context) => DashboardScreen(
                    userProfile: args,
                    service: _service,
                    onSelectTherapy: (String therapyId) {
                      Navigator.pushNamed(
                        context,
                        '/matching',
                        arguments: {
                          'profile': args,
                          'therapyType': therapyId,
                        },
                      );
                    },
                  ),
                );

              case '/settings':
                late final UserProfile profile;
                ValueChanged<UserProfile>? onProfileUpdated;

                if (args is Map<String, dynamic> &&
                    args['profile'] is UserProfile) {
                  profile = args['profile'] as UserProfile;
                  onProfileUpdated =
                  args['onProfileUpdated'] as ValueChanged<UserProfile>?;
                } else if (args is UserProfile) {
                  profile = args;
                } else {
                  return _fallbackWelcomeRoute();
                }

                return MaterialPageRoute(
                  settings: routeSettings,
                  builder: (context) => SettingsScreen(
                    userProfile: profile,
                    service: _service,
                    settings: widget.settings,
                    onProfileUpdated: (updated) {
                      onProfileUpdated?.call(updated);
                    },
                    onSignedOut: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/',
                            (route) => false,
                      );
                    },
                  ),
                );

              case '/matching':
                if (args is! Map<String, dynamic> ||
                    args['profile'] is! UserProfile ||
                    args['therapyType'] is! String) {
                  return _fallbackWelcomeRoute();
                }
                final profile = args['profile'] as UserProfile;
                final therapyType = args['therapyType'] as String;
                return MaterialPageRoute(
                  settings: routeSettings,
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
                if (args is! Map<String, dynamic> ||
                    args['profile'] is! UserProfile ||
                    args['therapyType'] is! String) {
                  return _fallbackWelcomeRoute();
                }
                final profile = args['profile'] as UserProfile;
                final therapyType = args['therapyType'] as String;
                final therapist = args['therapist'] as Therapist?;
                final peerGroup = args['peerGroup'] as PeerGroup?;
                final sessionFormat = args['sessionFormat'] as String? ?? 'chat';
                return MaterialPageRoute(
                  settings: routeSettings,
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
                return _fallbackWelcomeRoute();
            }
          },
        );
      },
    );
  }
}