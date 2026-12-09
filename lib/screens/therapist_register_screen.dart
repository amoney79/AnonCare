import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
  final _picker = ImagePicker();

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
  String _availability = 'Available today';
  final Set<String> _selectedSessionTypes = {'chat', 'audio', 'video'};
  bool _isSubmitting = false;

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

  Future<void> _pickPassportImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _passportBytes = bytes;
          _passportFileName = picked.name;
        });
        return;
      }
    } catch (_) {}

    try {
      final result = await FilePicker.pickFiles(type: FileType.image);
      if (result.isNotEmpty) {
        final platformFile = result.first;
        final bytes = await platformFile.readAsBytes();
        setState(() {
          _passportBytes = bytes;
          _passportFileName = platformFile.name;
        });
      }
    } catch (err) {
      debugPrint('Photo picker error: $err');
    }
  }

  Future<void> _submit() async {
    if (!widget.service.allowTherapistApplications) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Therapist applications are currently paused by Admin.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_passportBytes == null || _passportFileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please attach your real passport photo from device.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Passport photo & credentials uploaded to Supabase! Awaiting Admin verification.',
          ),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      widget.onRegistered(therapist);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registration error: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Therapist KYC & Registration'),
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
                    'Practitioner Account Credentials',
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
                    decoration: _dec('Password (min 6 chars)'),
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
                          'Government Registry & Identity KYC',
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
                          'Passport Photo (Attach from Device)',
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
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _pickPassportImage(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Choose from Gallery'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _pickPassportImage(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_outlined),
                                label: const Text('Take Photo'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                          ],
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
                      'Upload Passport & Submit Application',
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