import 'package:flutter/material.dart';
import '../services/app_state_repository.dart';

Future<void> showAdminLoginDialog(
    BuildContext context,
    AppStateRepository repository,
    VoidCallback onAuthenticated,
    ) async {
  final realNameController = TextEditingController();
  final emailController = TextEditingController();
  final passKeyController = TextEditingController(text: 'ADMIN2026');
  final formKey = GlobalKey<FormState>();

  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.admin_panel_settings_outlined,
              color: Color(0xFF4F46E5), size: 24),
          SizedBox(width: 10),
          Text(
            'Admin Console Sign In',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your administrative credentials to access KYC verifications, platform gatekeeping, and system controls.',
                style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 16),
              const Text(
                'Full Real Name',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF334155)),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: realNameController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'e.g., Alex Taylor',
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              const Text(
                'Official Admin Email',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF334155)),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'e.g., alex.taylor@anoncare.org',
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                validator: (v) => (v == null ||
                    !v.contains('@') ||
                    v.trim().isEmpty)
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: 14),
              const Text(
                'Admin Authorization Key',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF334155)),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: passKeyController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Passkey',
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Passkey required' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            repository.loginAdmin(
              realName: realNameController.text.trim(),
              email: emailController.text.trim(),
            );
            Navigator.pop(ctx);
            onAuthenticated();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4F46E5),
            foregroundColor: Colors.white,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Authenticate & Enter'),
        ),
      ],
    ),
  );
}
