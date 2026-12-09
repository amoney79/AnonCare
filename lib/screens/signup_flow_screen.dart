import 'package:flutter/material.dart';
import '../models/app_models.dart';

class SignupFlowScreen extends StatefulWidget {
  final ValueChanged<UserProfile> onComplete;

  const SignupFlowScreen({super.key, required this.onComplete});

  @override
  State<SignupFlowScreen> createState() => _SignupFlowScreenState();
}

class _SignupFlowScreenState extends State<SignupFlowScreen> {
  bool _isExistingUser = false;
  int _step = 1;
  final TextEditingController _pseudonymController = TextEditingController();
  String _selectedAvatar = 'fox';

  @override
  void dispose() {
    _pseudonymController.dispose();
    super.dispose();
  }

  void _handleContinue() {
    final pseudonym = _pseudonymController.text.trim();
    if (pseudonym.isEmpty) return;

    if (_isExistingUser) {
      widget.onComplete(
        UserProfile(
          id: 'user_${pseudonym.toLowerCase()}',
          pseudonym: pseudonym,
          avatar: _selectedAvatar.isEmpty ? 'fox' : _selectedAvatar,
        ),
      );
    } else {
      if (_step == 1) {
        setState(() => _step = 2);
      } else if (_step == 2 && _selectedAvatar.isNotEmpty) {
        widget.onComplete(
          UserProfile(
            id: 'user_${DateTime.now().millisecondsSinceEpoch}',
            pseudonym: pseudonym,
            avatar: _selectedAvatar,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPseudonymValid = _pseudonymController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(_isExistingUser ? 'Sign In to Account' : 'Create Anonymous Account'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Mode Switcher (Sign In vs Create Account)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Create Account')),
                            selected: !_isExistingUser,
                            onSelected: (_) => setState(() {
                              _isExistingUser = false;
                              _step = 1;
                            }),
                          ),
                        ),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Sign In')),
                            selected: _isExistingUser,
                            onSelected: (_) => setState(() {
                              _isExistingUser = true;
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Privacy Notice
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined,
                            color: Color(0xFF4F46E5), size: 20),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your privacy is protected',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF312E81),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'We use encrypted pseudonyms and ephemeral IDs. Your identity remains protected.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: Color(0xFF4338CA),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (!_isExistingUser) ...[
                    // Progress Indicator
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: _step >= 1
                                  ? const Color(0xFF4F46E5)
                                  : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: _step >= 2
                                  ? const Color(0xFF4F46E5)
                                  : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  if (_isExistingUser || _step == 1) ...[
                    Text(
                      _isExistingUser
                          ? 'Enter your Pseudonym'
                          : 'Choose your Pseudonym',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isExistingUser
                          ? 'Enter the pseudonym associated with your previous sessions to sign in.'
                          : 'This is how you will be identified in sessions. Pick any name you like.',
                      style: const TextStyle(fontSize: 15, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Pseudonym',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _pseudonymController,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _handleContinue(),
                      decoration: InputDecoration(
                        hintText: 'e.g., Phoenix, River, Sky...',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                          const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: isPseudonymValid ? _handleContinue : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFCBD5E1),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isExistingUser ? 'Sign In & Access Dashboard' : 'Continue',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ] else ...[
                    const Text(
                      'Pick your avatar',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose an avatar to represent you in sessions.',
                      style: TextStyle(fontSize: 15, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 24),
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
                            onPressed: () => setState(() => _step = 1),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF334155),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _selectedAvatar.isNotEmpty
                                ? _handleContinue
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
                            child: const Text('Complete Signup'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
