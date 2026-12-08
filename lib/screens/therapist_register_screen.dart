import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class TherapistRegisterScreen extends StatefulWidget {
  final AppStateRepository repository;
  final VoidCallback onRegistered;

  const TherapistRegisterScreen({
    super.key,
    required this.repository,
    required this.onRegistered,
  });

  @override
  State<TherapistRegisterScreen> createState() =>
      _TherapistRegisterScreenState();
}

class _TherapistRegisterScreenState extends State<TherapistRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Confidential KYC Controllers
  final _legalNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _passportPhotoController = TextEditingController();

  // Public Anonymous Profile Controllers
  final _pseudonymController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();

  String _selectedCategory = 'cbt';
  String _availability = 'Available today';
  final Set<String> _selectedSessionTypes = {'chat'};

  @override
  void dispose() {
    _legalNameController.dispose();
    _emailController.dispose();
    _licenseNumberController.dispose();
    _passportPhotoController.dispose();
    _pseudonymController.dispose();
    _specialtyController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPassportPhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (photo != null) {
        setState(() {
          _passportPhotoController.text = photo.path;
        });
        return;
      }
    } catch (_) {}

    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      if (result != null && result.files.single.path != null) {
        setState(() {
          _passportPhotoController.text = result.files.single.path!;
        });
      }
    } catch (e) {
      debugPrint('Photo picker error: $e');
    }
  }

  void _submit() {
    if (!widget.repository.allowTherapistApplications) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Therapist applications are currently paused by the administrator.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate() || _selectedSessionTypes.isEmpty) {
      return;
    }

    final newTherapist = Therapist(
      id: 'therapist_${DateTime.now().millisecondsSinceEpoch}',
      legalName: _legalNameController.text.trim(),
      email: _emailController.text.trim(),
      licenseNumber: _licenseNumberController.text.trim(),
      passportPhotoRef: _passportPhotoController.text.trim(),
      govtVerified: false,
      verificationStatus: VerificationStatus.pending,
      pseudonym: _pseudonymController.text.trim(),
      therapyCategory: _selectedCategory,
      specialty: _specialtyController.text.trim(),
      experience: '${_experienceController.text.trim()} years',
      availability: _availability,
      sessionTypes: _selectedSessionTypes.toList(),
      bio: _bioController.text.trim(),
    );

    widget.repository.registerTherapist(newTherapist);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Application submitted for ${newTherapist.pseudonym}. Pending government & admin approval.',
        ),
        backgroundColor: const Color(0xFF4F46E5),
      ),
    );

    widget.onRegistered();
  }

  @override
  Widget build(BuildContext context) {
    final photoPath = _passportPhotoController.text.trim();
    final hasLocalPhoto = photoPath.isNotEmpty && File(photoPath).existsSync();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Therapist Credentialing & Signup',
          style: TextStyle(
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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Confidential KYC Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.verified_user_outlined,
                                color: Color(0xFF4F46E5), size: 22),
                            SizedBox(width: 8),
                            Text(
                              'Confidential Identity & License KYC',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF312E81),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Visible only to platform administrators for manual government registry verification. Never shown to clients.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF4338CA),
                          ),
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('Full Legal Name'),
                        TextFormField(
                          controller: _legalNameController,
                          decoration:
                          _inputDecoration('e.g., Dr. Morgan Rivers'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Legal name is required for verification'
                              : null,
                        ),
                        const SizedBox(height: 14),

                        _buildLabel('Official Email Address'),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration:
                          _inputDecoration('e.g., morgan.rivers@hospital.org'),
                          validator: (v) => (v == null ||
                              !v.contains('@') ||
                              v.trim().isEmpty)
                              ? 'Official email is required'
                              : null,
                        ),
                        const SizedBox(height: 14),

                        _buildLabel('Practitioner License Number'),
                        TextFormField(
                          controller: _licenseNumberController,
                          decoration: _inputDecoration('e.g., PSY-KE-2026-8491'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'License number is required'
                              : null,
                        ),
                        const SizedBox(height: 14),

                        _buildLabel('Attach Passport Photo / Government ID'),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _passportPhotoController,
                                decoration: _inputDecoration(
                                    'Selected photo path or URL'),
                                validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Passport photo is required'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: _pickPassportPhoto,
                              icon: const Icon(Icons.photo_library, size: 18),
                              label: const Text('Pick Image'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF4F46E5),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(
                                      color: Color(0xFFC7D2FE)),
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (hasLocalPhoto) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: const Color(0xFF4F46E5)),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.file(
                                  File(photoPath),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Photo attached successfully!',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'Public Anonymous Practitioner Profile',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'This anonymous profile becomes visible to clients once approved by an admin.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Public Pseudonym'),
                  TextFormField(
                    controller: _pseudonymController,
                    decoration: _inputDecoration('e.g., TherapistMR'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter a public pseudonym'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Primary Therapy Track'),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedCategory,
                    decoration: _inputDecoration(''),
                    items: const [
                      DropdownMenuItem(
                        value: 'cbt',
                        child: Text('CBT (Cognitive Behavioral Therapy)'),
                      ),
                      DropdownMenuItem(
                        value: 'dbt',
                        child: Text('DBT (Dialectical Behavior Therapy)'),
                      ),
                      DropdownMenuItem(
                        value: 'mindfulness',
                        child: Text('Mindfulness Practice'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Focus Area / Specialty'),
                  TextFormField(
                    controller: _specialtyController,
                    decoration:
                    _inputDecoration('e.g., CBT & Anxiety Management'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your specialty'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Years of Experience'),
                            TextFormField(
                              controller: _experienceController,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration('e.g., 8'),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Availability'),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _availability,
                              decoration: _inputDecoration(''),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Available today',
                                  child: Text('Available today'),
                                ),
                                DropdownMenuItem(
                                  value: 'Next available: Tomorrow',
                                  child: Text('Tomorrow'),
                                ),
                                DropdownMenuItem(
                                  value: 'Available this week',
                                  child: Text('This week'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _availability = val);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Supported Session Formats'),
                  Wrap(
                    spacing: 10,
                    children: [
                      _formatChip('chat', 'Chat', Icons.chat_bubble_outline),
                      _formatChip('audio', 'Audio', Icons.mic_none),
                      _formatChip('video', 'Video', Icons.videocam_outlined),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Short Bio'),
                  TextFormField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: _inputDecoration(
                      'Describe your approach and areas of expertise...',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please provide a short bio'
                        : null,
                  ),
                  const SizedBox(height: 28),

                  ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Submit Credentials for Verification',
                      style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF334155),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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

  Widget _formatChip(String id, String label, IconData icon) {
    final selected = _selectedSessionTypes.contains(id);
    return FilterChip(
      selected: selected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color:
            selected ? const Color(0xFF4338CA) : const Color(0xFF475569),
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selectedColor: const Color(0xFFEEF2FF),
      checkmarkColor: const Color(0xFF4F46E5),
      onSelected: (bool value) {
        setState(() {
          if (value) {
            _selectedSessionTypes.add(id);
          } else if (_selectedSessionTypes.length > 1) {
            _selectedSessionTypes.remove(id);
          }
        });
      },
    );
  }
}
