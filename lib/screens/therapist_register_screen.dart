import 'package:flutter/material.dart';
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
  final _pseudonymController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();

  String _selectedCategory = 'cbt';
  String _availability = 'Available today';
  final Set<String> _selectedSessionTypes = {'chat'};

  @override
  void dispose() {
    _pseudonymController.dispose();
    _specialtyController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _selectedSessionTypes.isEmpty) {
      return;
    }

    final newTherapist = Therapist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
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
          '${newTherapist.pseudonym} registered and is now live for matching!',
        ),
        backgroundColor: const Color(0xFF16A34A),
      ),
    );

    widget.onRegistered();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Therapist Registration',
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
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Join as a Licensed Practitioner',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Create your anonymous practitioner profile so clients can match with you.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel('Practitioner Pseudonym'),
                  TextFormField(
                    controller: _pseudonymController,
                    decoration: _inputDecoration('e.g., TherapistMR'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter a pseudonym'
                        : null,
                  ),
                  const SizedBox(height: 18),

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
                  const SizedBox(height: 18),

                  _buildLabel('Focus Area / Specialty'),
                  TextFormField(
                    controller: _specialtyController,
                    decoration:
                    _inputDecoration('e.g., CBT & Anxiety Management'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your specialty'
                        : null,
                  ),
                  const SizedBox(height: 18),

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
                  const SizedBox(height: 18),

                  _buildLabel('Supported Session Formats'),
                  Wrap(
                    spacing: 10,
                    children: [
                      _formatChip('chat', 'Chat', Icons.chat_bubble_outline),
                      _formatChip('audio', 'Audio', Icons.mic_none),
                      _formatChip('video', 'Video', Icons.videocam_outlined),
                    ],
                  ),
                  const SizedBox(height: 18),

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
                      'Complete Therapist Registration',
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
          fontSize: 14,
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