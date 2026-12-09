import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class AdminAuthScreen extends StatefulWidget {
  final SupabaseService service;
  final ValueChanged<AdminProfile> onAuthenticated;

  const AdminAuthScreen({
    super.key,
    required this.service,
    required this.onAuthenticated,
  });

  @override
  State<AdminAuthScreen> createState() => _AdminAuthScreenState();
}

class _AdminAuthScreenState extends State<AdminAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _realNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegister = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _realNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final admin = await widget.service.signInOrRegisterAdmin(
        realName: _realNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        isRegister: _isRegister,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Identity masked as ${admin.pseudonym} for Admin Session.',
          ),
          backgroundColor: const Color(0xFF4F46E5),
        ),
      );
      widget.onAuthenticated(admin);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Admin Auth Error: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(_isRegister ? 'Create Admin Account' : 'Admin Portal Sign In'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _isRegister
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isRegister
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFC7D2FE),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isRegister
                              ? Icons.admin_panel_settings
                              : Icons.lock_person_outlined,
                          color: _isRegister
                              ? const Color(0xFF16A34A)
                              : const Color(0xFF4F46E5),
                          size: 26,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isRegister
                                    ? 'First-Time Admin Registration'
                                    : 'Existing Admin Authentication',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: _isRegister
                                      ? const Color(0xFF166534)
                                      : const Color(0xFF312E81),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isRegister
                                    ? 'Register your official credentials. Real Name & Email stay encrypted and are masked as an Admin Pseudonym.'
                                    : 'Sign in to access manual KYC reviews, platform toggles, and security controls.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: _isRegister
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF4338CA),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (_isRegister) ...[
                    TextFormField(
                      controller: _realNameController,
                      decoration: const InputDecoration(
                        labelText: 'Admin Real Name',
                        hintText: 'e.g., Joseph Makenzi',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                  ],

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Official Admin Email',
                      hintText: 'admin@anoncare.org',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Minimum 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isRegister
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Text(
                      _isRegister
                          ? 'Create Admin Account & Authenticate'
                          : 'Sign In to Admin Console',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 14),

                  OutlinedButton(
                    onPressed: () =>
                        setState(() => _isRegister = !_isRegister),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _isRegister
                          ? 'Already have an admin account? Sign In'
                          : 'First-time admin? Create Admin Account',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
