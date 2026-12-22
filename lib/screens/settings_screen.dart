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
  bool _isSavingProfile = false;
  bool isDeletingAccount = false;

  static const List<String> _fontOptions = ['System', 'Serif', 'Monospace'];

  bool get _isSigningOut => null;

  @override
  void initState() {
    super.initState();
    _pseudonymController =
        TextEditingController(text: widget.userProfile.pseudonym);
    _emailController = TextEditingController(text: widget.userProfile.email ?? '');
    _selectedAvatar = widget.userProfile.avatar;
  }
  @override
  void dispose() {
    _pseudonymController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future <void> _savedProfile() async {
    final pseudo = _pseudonymController.text.trim();
    final email = _emailController.text.trim();

    if(pseudo.length < 3) {
      _showSnack('Pseudonym must be at least 3 characters.', isError: true);
      return;
    }
      if(email.isNotEmpty && !email.contains('@')) {
        _showSnack('Enter a valid email address.', isError : true);
        return;
      }

      setState(() => _isSavingProfile = true);
      try{
        final updated = await widget.service.updateClientProfile(
            userId: widget.userProfile.id,
            pseudonym: pseudo,
            avatar: _selectedAvatar,
            email: email
        );
        widget.onProfileUpdated(updated) ;
        if(!mounted) return;
        _showSnack(
            updated.isAdmin
                ? 'Profile saved. Ad in active.'
                : 'Profile updated',
          isError: false,
        );
      } catch (e) {
        if(!mounted) return;
        _showSnack(
            'Failed to update profile: ${e.toString().replaceFirst('Exception: ', '')}',
          isError: true,
        );
      } finally {
        if(mounted) setState(() => _isSavingProfile = false );
      }
    }

    Future<void> _handleSignOut() async {
    if(_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await widget.service.client.auth.signOut();
    } catch (_) {
      //Anonymous client profiles may not have an active Supabase auth session
    } finally {
      widget.service.currentAdmin = null;
      widget.service.currentTherapist = null;
      if(mounted) setState (() => _isSigningOut = false);
      widget.onSignedOut();
    }
    }
    Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This permanently removes your account from AnonCare. This action cannot be undone.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          )
        ],
      )
    )
    }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    throw UnimplementedError();
  }
  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    throw UnimplementedError();
  }

  void _showSnack(String s, {required bool isError}) {}

class AppSettings {
}