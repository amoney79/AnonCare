import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class SignupFlowScreen extends StatefulWidget {
  final SupabaseService service;
  final ValueChanged<UserProfile> onComplete;

  const SignupFlowScreen({
    super.key,
    required this.service,
    required this.onComplete,
  });

  @override
  State<SignupFlowScreen> createState() => _SignupFlowScreenState();
}

class _SignupFlowScreenState extends State<SignupFlowScreen> {
  bool _isSignInMode = false;
  int _createStep = 1; // 1: Pseudonym & Email, 2: Secret Passphrase, 3: Avatar
  bool _isLoading = false;
  bool _obscurePassphrase = true;
  String? _errorMessage;

  final TextEditingController _pseudonymController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _confirmPassphraseController =
  TextEditingController();
  String _selectedAvatar = 'fox';

  @override
  void dispose() {
    _pseudonymController.dispose();
    _emailController.dispose();
    _passphraseController.dispose();
    _confirmPassphraseController.dispose();
    super.dispose();
  }

  void _switchMode(bool signIn) {
    setState(() {
      _isSignInMode = signIn;
      _createStep = 1;
      _errorMessage = null;
      _passphraseController.clear();
      _confirmPassphraseController.clear();
    });
  }

  Future<void> _handleSignIn() async {
    final pseudonym = _pseudonymController.text.trim();
    final passphrase = _passphraseController.text.trim();
    if (pseudonym.isEmpty || passphrase.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await widget.service.signInAnonymousClient(
        pseudonym: pseudonym,
        passphrase: passphrase,
      );
      if (!mounted) return;
      if (profile.isAdmin) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Admin email verified — Admin Console unlocked.'),
            backgroundColor: Color(0xFF4F46E5),
          ),
        );
      }
      widget.onComplete(profile);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleCreateAccountStep() async {
    final pseudonym = _pseudonymController.text.trim();
    final email = _emailController.text.trim();
    final passphrase = _passphraseController.text.trim();
    final confirm = _confirmPassphraseController.text.trim();

    setState(() => _errorMessage = null);

    if (_createStep == 1) {
      if (pseudonym.length < 3) {
        setState(() =>
        _errorMessage = 'Pseudonym must be at least 3 characters long.');
        return;
      }
      if (email.isNotEmpty && !email.contains('@')) {
        setState(() =>
        _errorMessage = 'Enter a valid email address or leave it blank.');
        return;
      }
      setState(() => _createStep = 2);
    } else if (_createStep == 2) {
      if (passphrase.length < 4) {
        setState(() => _errorMessage =
        'Secret passphrase must be at least 4 characters.');
        return;
      }
      if (passphrase != confirm) {
        setState(() => _errorMessage = 'Secret passphrases do not match.');
        return;
      }
      setState(() => _createStep = 3);
    } else if (_createStep == 3) {
      setState(() => _isLoading = true);
      try {
        final profile = await widget.service.createAnonymousClient(
          pseudonym: pseudonym,
          passphrase: passphrase,
          avatar: _selectedAvatar,
          email: email,
        );
        if (!mounted) return;
        if (profile.isAdmin) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin email validated — Admin Console unlocked.'),
              backgroundColor: Color(0xFF4F46E5),
            ),
          );
        }
        widget.onComplete(profile);
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          if (_errorMessage!.contains('already taken')) {
            _createStep = 1;
          }
        });
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _isSignInMode ? 'Retrieve Your Account' : 'Create Anonymous Account',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Segmented Toggle
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _modeTabButton(
                            title: 'Create Account',
                            icon: Icons.person_add_alt_1_outlined,
                            active: !_isSignInMode,
                            onTap: () => _switchMode(false),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _modeTabButton(
                            title: 'Sign In',
                            icon: Icons.login_rounded,
                            active: _isSignInMode,
                            onTap: () => _switchMode(true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Privacy Notice
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.shield_outlined,
                            color: Color(0xFF4F46E5), size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _isSignInMode
                                ? 'Enter your saved Pseudonym and Secret Passphrase to restore your account.'
                                : 'Email is optional. If an official Admin email is entered, the Admin Console unlocks automatically.',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: Color(0xFF312E81),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: Color(0xFFDC2626), size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF991B1B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_isSignInMode) ...[
                    const Text(
                      'Welcome Back',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sign in with your anonymous credentials to retrieve your account.',
                      style: TextStyle(fontSize: 14.5, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 22),

                    _fieldLabel('Your Pseudonym'),
                    TextField(
                      controller: _pseudonymController,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                      decoration: _inputDecoration(
                        hint: 'e.g., Phoenix',
                        icon: Icons.badge_outlined,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _fieldLabel('Secret Passphrase / PIN'),
                    TextField(
                      controller: _passphraseController,
                      obscureText: _obscurePassphrase,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _handleSignIn(),
                      decoration: _inputDecoration(
                        hint: 'Enter your secret passphrase',
                        icon: Icons.key_outlined,
                        suffix: IconButton(
                          icon: Icon(
                            _obscurePassphrase
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: const Color(0xFF64748B),
                          ),
                          onPressed: () => setState(
                                  () => _obscurePassphrase = !_obscurePassphrase),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    ElevatedButton.icon(
                      onPressed: (_pseudonymController.text.trim().isNotEmpty &&
                          _passphraseController.text.trim().isNotEmpty &&
                          !_isLoading)
                          ? _handleSignIn
                          : null,
                      icon: _isLoading
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                          : const Icon(Icons.lock_open_outlined, size: 18),
                      label: Text(
                        _isLoading
                            ? 'Retrieving Account...'
                            : 'Sign In & Retrieve Account',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFCBD5E1),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: List.generate(3, (i) {
                        final active = _createStep >= (i + 1);
                        return Expanded(
                          child: Container(
                            height: 5,
                            margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFF4F46E5)
                                  : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Step $_createStep of 3',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_createStep == 1) ...[
                      const Text(
                        'Step 1: Identity & Optional Email',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Choose your anonymous pseudonym. Add an email if you are an Admin to unlock the Admin Console.',
                        style: TextStyle(fontSize: 14.5, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 22),

                      _fieldLabel('Pseudonym'),
                      TextField(
                        controller: _pseudonymController,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        decoration: _inputDecoration(
                          hint: 'e.g., Phoenix, River, Sky...',
                          icon: Icons.badge_outlined,
                        ),
                      ),
                      const SizedBox(height: 16),

                      _fieldLabel(
                          'Email Address (Optional — Required for Admin Access)'),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _handleCreateAccountStep(),
                        decoration: _inputDecoration(
                          hint:
                          'Leave blank for full anonymity, or enter email',
                          icon: Icons.email_outlined,
                        ),
                      ),
                      const SizedBox(height: 24),

                      ElevatedButton(
                        onPressed:
                        _pseudonymController.text.trim().length >= 3
                            ? _handleCreateAccountStep
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFCBD5E1),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Next: Set Recovery Passphrase',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ] else if (_createStep == 2) ...[
                      const Text(
                        'Step 2: Set a Secret Passphrase',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Protects "${_pseudonymController.text.trim()}" so only you can sign back in later.',
                        style: const TextStyle(
                            fontSize: 14.5, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 22),
                      _fieldLabel('Secret Passphrase / PIN (min 4 chars)'),
                      TextField(
                        controller: _passphraseController,
                        autofocus: true,
                        obscureText: _obscurePassphrase,
                        onChanged: (_) => setState(() {}),
                        decoration: _inputDecoration(
                          hint: 'Create a memorable passphrase',
                          icon: Icons.key_outlined,
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePassphrase
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () => setState(
                                    () => _obscurePassphrase = !_obscurePassphrase),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel('Confirm Secret Passphrase'),
                      TextField(
                        controller: _confirmPassphraseController,
                        obscureText: _obscurePassphrase,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _handleCreateAccountStep(),
                        decoration: _inputDecoration(
                          hint: 'Re-enter passphrase',
                          icon: Icons.check_circle_outline,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => _createStep = 1),
                              style: OutlinedButton.styleFrom(
                                padding:
                                const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Back'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: (_passphraseController.text
                                  .trim()
                                  .length >=
                                  4 &&
                                  _confirmPassphraseController.text.trim() ==
                                      _passphraseController.text.trim())
                                  ? _handleCreateAccountStep
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F46E5),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                const Color(0xFFCBD5E1),
                                padding:
                                const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Next: Pick Avatar',
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      const Text(
                        'Step 3: Pick Your Avatar',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'This avatar will be saved to your profile whenever you sign in.',
                        style: TextStyle(fontSize: 14.5, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 22),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: kAvatarOptions.length,
                        itemBuilder: (context, index) {
                          final avatar = kAvatarOptions[index];
                          final isSelected = _selectedAvatar == avatar.id;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedAvatar = avatar.id),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: avatar.bgColor,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF4F46E5)
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    avatar.emoji,
                                    style: const TextStyle(fontSize: 34),
                                  ),
                                ),
                                if (isSelected)
                                  Positioned(
                                    top: -6,
                                    right: -6,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF4F46E5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.check,
                                          size: 14, color: Colors.white),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () => setState(() => _createStep = 2),
                              style: OutlinedButton.styleFrom(
                                padding:
                                const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Back'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed:
                              _isLoading ? null : _handleCreateAccountStep,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F46E5),
                                foregroundColor: Colors.white,
                                padding:
                                const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                                  : const Text(
                                'Create & Enter Dashboard',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTabButton({
    required String title,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: active
              ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color:
              active ? const Color(0xFF4F46E5) : const Color(0xFF64748B),
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color:
                active ? const Color(0xFF0F172A) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Color(0xFF334155),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
      prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF4F46E5), width: 2),
      ),
    );
  }
}
