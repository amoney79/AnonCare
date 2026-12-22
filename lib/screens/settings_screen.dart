import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_settings.dart';
import '../services/supabase_service.dart';

class SettingsScreen extends StatefulWidget {
  final UserProfile userProfile;
  final SupabaseService service;
  final AppSettings settings;
  final ValueChanged<UserProfile> onProfileUpdated;
  final VoidCallback onSignedOut;

  const SettingsScreen({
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
  bool _isDeletingAccount = false;

  static const List<String> _fontOptions = ['System', 'Serif', 'Monospace'];

  @override
  void initState() {
    super.initState();
    _pseudonymController =
        TextEditingController(text: widget.userProfile.pseudonym);
    _emailController =
        TextEditingController(text: widget.userProfile.email ?? '');
    _selectedAvatar = widget.userProfile.avatar;
  }

  @override
  void dispose() {
    _pseudonymController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final pseudo = _pseudonymController.text.trim();
    final email = _emailController.text.trim();

    if (pseudo.length < 3) {
      _showSnack('Pseudonym must be at least 3 characters.', isError: true);
      return;
    }
    if (email.isNotEmpty && !email.contains('@')) {
      _showSnack('Enter a valid email address or leave it blank.',
          isError: true);
      return;
    }

    setState(() => _isSavingProfile = true);
    try {
      final updated = await widget.service.updateClientProfile(
        userId: widget.userProfile.id,
        pseudonym: pseudo,
        avatar: _selectedAvatar,
        email: email,
      );
      widget.onProfileUpdated(updated);
      if (!mounted) return;
      _showSnack(
        updated.isAdmin
            ? 'Profile saved. Admin Console access is active.'
            : 'Profile updated.',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        'Failed to update profile: ${e.toString().replaceFirst('Exception: ', '')}',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  void _confirmDeleteAccount() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This permanently removes your anonymous client profile from AnonCare. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _isDeletingAccount
                ? null
                : () async {
              setState(() => _isDeletingAccount = true);
              try {
                await widget.service
                    .deleteClientAccount(widget.userProfile.id);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                widget.onSignedOut();
              } catch (e) {
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _showSnack(
                  'Could not delete account: ${e.toString().replaceFirst('Exception: ', '')}',
                  isError: true,
                );
              } finally {
                if (mounted) setState(() => _isDeletingAccount = false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
        isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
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

        return Scaffold(
          appBar: AppBar(
            title: const Text('Settings'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile & Admin Email Verification
                    _SectionCard(
                      title: 'Profile & Identity',
                      icon: Icons.person_outline,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _pseudonymController,
                            decoration: const InputDecoration(
                              labelText: 'Pseudonym',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Recovery / Admin Email (Optional)',
                              helperText:
                              'Matching an admin email unlocks the Admin Console.',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Avatar',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: kAvatarOptions.map((avatar) {
                              final selected = _selectedAvatar == avatar.id;
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () =>
                                    setState(() => _selectedAvatar = avatar.id),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: avatar.bgColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFF4F46E5)
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: Text(
                                    avatar.emoji,
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isSavingProfile ? null : _saveProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F46E5),
                                foregroundColor: Colors.white,
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _isSavingProfile
                                    ? 'Saving...'
                                    : 'Save Profile Changes',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Theme Mode
                    _SectionCard(
                      title: 'Appearance Mode',
                      icon: Icons.brightness_6_outlined,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(Icons.phone_android_outlined),
                          ),
                        ],
                        selected: {s.themeMode},
                        onSelectionChanged: (selection) =>
                            s.setThemeMode(selection.first),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Text Size & Font
                    _SectionCard(
                      title: 'Text Size & Font',
                      icon: Icons.text_fields,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Text Size'),
                              Text(
                                '${(s.textScale * 100).round()}%',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          Slider(
                            value: s.textScale,
                            min: 0.85,
                            max: 1.35,
                            divisions: 5,
                            label: '${(s.textScale * 100).round()}%',
                            onChanged: s.setTextScale,
                          ),
                          const SizedBox(height: 8),
                          const Text('Font Family'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: _fontOptions.map((font) {
                              return ChoiceChip(
                                label: Text(font),
                                selected: s.fontFamily == font,
                                onSelected: (_) => s.setFontFamily(font),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border:
                              Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Text(
                              'Preview: "Take a slow breath—you are safe here."',
                              style: TextStyle(fontFamily: activeFont),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Session Wallpaper
                    _SectionCard(
                      title: 'Session Wallpaper',
                      icon: Icons.wallpaper_outlined,
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: kSessionWallpapers.map((wp) {
                          final isActive = s.sessionWallpaperId == wp.id;
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => s.setSessionWallpaper(wp.id),
                            child: Column(
                              children: [
                                Container(
                                  width: 86,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: wp.gradient,
                                    ),
                                    border: Border.all(
                                      color: isActive
                                          ? const Color(0xFF4F46E5)
                                          : const Color(0xFFCBD5E1),
                                      width: isActive ? 2.5 : 1,
                                    ),
                                  ),
                                  child: isActive
                                      ? const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF4F46E5),
                                    size: 22,
                                  )
                                      : null,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  wp.label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Account Controls
                    _SectionCard(
                      title: 'Account',
                      icon: Icons.manage_accounts_outlined,
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.logout),
                            title: const Text('Sign Out'),
                            onTap: widget.onSignedOut,
                          ),
                          const Divider(),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.delete_forever_outlined,
                              color: Color(0xFFDC2626),
                            ),
                            title: const Text(
                              'Delete Account',
                              style: TextStyle(color: Color(0xFFDC2626)),
                            ),
                            onTap: _confirmDeleteAccount,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: const Color(0xFF4F46E5)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}