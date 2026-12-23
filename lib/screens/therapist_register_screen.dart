import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class TherapistRegisterScreen extends StatefulWidget {
  final SupabaseService service;
  final ValueChanged<Therapist> onRegistered;

  const TherapistRegisterScreen({
    super.key,
    required this.service,
    required this.onRegistered,
  });

  @override
  State<TherapistRegisterScreen> createState() =>
      _TherapistRegisterScreenState();
}

class _TherapistRegisterScreenState extends State<TherapistRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _legalNameController = TextEditingController();
  final _licenseNumberController = TextEditingController();

  final _pseudonymController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();

  Uint8List? _passportBytes;
  String? _passportFileName;

  String _selectedCategory = 'cbt';
  final String _availability = 'Available today';
  final Set<String> _selectedSessionTypes = {'chat', 'audio', 'video'};

  bool _isSubmitting = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _legalNameController.dispose();
    _licenseNumberController.dispose();
    _pseudonymController.dispose();
    _specialtyController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPassportImage() async {
    try {
      final result = await FilePicker.pickFiles(type: FileType.image);
      if (result.isNotEmpty) {
        final platformFile = result.first;
        final bytes = await platformFile.readAsBytes();
        setState(() {
          _passportBytes = bytes;
          _passportFileName = platformFile.name;
          _statusMessage = null;
        });
      }
    } catch (err) {
      debugPrint('Photo picker error: $err');
      setState(() {
        _statusIsError = true;
        _statusMessage = 'Error selecting passport image file: $err';
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _statusMessage = null);

    if (!widget.service.allowTherapistApplications) {
      setState(() {
        _statusIsError = true;
        _statusMessage =
            'Therapist applications are currently paused by System Administrator.';
      });
      return;
    }

    if (!_formKey.currentState!.validate()) {
      setState(() {
        _statusIsError = true;
        _statusMessage =
            'Please fill in all required fields highlighted above.';
      });
      return;
    }

    if (_passportBytes == null || _passportFileName == null) {
      setState(() {
        _statusIsError = true;
        _statusMessage =
            'A passport photo file attachment is required for identity verification.';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final therapist = await widget.service.registerTherapistApplication(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        legalName: _legalNameController.text.trim(),
        licenseNumber: _licenseNumberController.text.trim(),
        passportBytes: _passportBytes!,
        passportFileName: _passportFileName!,
        pseudonym: _pseudonymController.text.trim(),
        therapyCategory: _selectedCategory,
        specialty: _specialtyController.text.trim(),
        experience: '${_experienceController.text.trim()} years',
        availability: _availability,
        sessionTypes: _selectedSessionTypes.toList(),
        bio: _bioController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _statusIsError = false;
        _statusMessage =
            'Credentials & KYC Passport uploaded successfully! Awaiting Admin approval.';
      });

      widget.onRegistered(therapist);
    } catch (e) {
      if (!mounted) return;
      final rawError = e.toString().replaceAll("Exception: ", "");
      setState(() {
        _statusIsError = true;
        if (rawError.contains('row-level security') ||
            rawError.contains('policy')) {
          _statusMessage =
              'Database RLS Restriction: Row-Level Security policy blocked therapist insertion. '
              'Run the SQL fix script in Supabase SQL editor to allow therapist registration.';
        } else if (rawError.contains('confirm your email')) {
          _statusMessage =
              'Verification Email Sent: Please check your inbox (${_emailController.text.trim()}) to confirm your email link, then click Submit Credentials again.';
        } else {
          _statusMessage = 'Registration Failed: $rawError';
        }
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Therapist Registration'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Account Login Credentials
                  const Text(
                    'Account Credentials',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _dec('Email Address'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Valid email required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: _dec('Password'),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Minimum 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 24),

                  // Confidential KYC Section
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Identity KYC',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF312E81),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Reviewed exclusively by Admin against government licensing records.',
                          style: TextStyle(
                              fontSize: 12.5, color: Color(0xFF4338CA)),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _legalNameController,
                          decoration: _dec('Full Legal Name'),
                          validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _licenseNumberController,
                          decoration: _dec('Practitioner License Number'),
                          validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Passport Photo',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF312E81),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_passportBytes != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              _passportBytes!,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Selected: $_passportFileName',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF15803D)),
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickPassportImage,
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Upload Passport Photo'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding:
                              const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'Public Anonymous Profile',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pseudonymController,
                    decoration: _dec('Public Pseudonym (e.g., TherapistMR)'),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: _dec('Therapy Track'),
                    items: const [
                      DropdownMenuItem(value: 'cbt', child: Text('CBT')),
                      DropdownMenuItem(value: 'dbt', child: Text('DBT')),
                      DropdownMenuItem(
                          value: 'mindfulness', child: Text('Mindfulness')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCategory = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _specialtyController,
                    decoration: _dec('Focus Area / Specialty'),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _experienceController,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Years of Experience'),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: _dec('Short Bio'),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 24),

                  // Persistent Field-Level Alert Message Banner
                  if (_statusMessage != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _statusIsError
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _statusIsError
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFBBF7D0),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _statusIsError
                                ? Icons.error_outline
                                : Icons.check_circle_outline,
                            color: _statusIsError
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF16A34A),
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _statusIsError
                                      ? 'Registration Error'
                                      : 'Application Submitted',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _statusIsError
                                        ? const Color(0xFF991B1B)
                                        : const Color(0xFF166534),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _statusMessage!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                    color: _statusIsError
                                        ? const Color(0xFFB91C1C)
                                        : const Color(0xFF15803D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                        : const Text(
                      'Submit Credentials',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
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

  InputDecoration _dec(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
