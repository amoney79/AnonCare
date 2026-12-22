import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class SettingsScreen extends StatefulWidget {
  final UserProfile userProfile;
  final SupabaseService service;
  final AppSettings settings;
  final ValueChanged<UserProfile> onProfileUpdated;
  final VoidCallback onSignedOut;

  const SettingsScreen ({
    super.key,
    required this.userProfile,
    required this.service,
    required this.settings,
    required this.onProfileUpdated,
    required this.onSignedOut,
});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();

}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _pseudonymController;
  late final TextEditingController _emailController;
  late String _selectedAvatar;
  bool __isSavingProfile = false;
  bool isDeletingAccount = false;

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    throw UnimplementedError();
  }
}

class AppSettings {
}