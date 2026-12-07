import 'dart:ui';

import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class TherapistRegisterScreen extends StatefulWidget {
  final AppStateRepository repository;
  final VoidCallback onRegistered;

  const TherapistRegisterScreen ({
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
  void dispose(){
    _pseudonymController.dispose();
    _specialtyController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _submit() {
    if(!_formKey.currentState!.validate() || _selectedSessionTypes.isEmpty) {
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
          content: Text('${newTherapist.pseudonym} registered and is now live for matching!',
        ),
      backgroundColor: const Color(0xFF16A34A),
        ),
    );
    widget.onRegistered();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(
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
                crossAxisAlignment:  CrossAxisAlignment.stretch,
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
                  const Text (
                    'Create your anonymous profile so clients can match with you.',
                    style: TextStyle( fontSize: 14, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel('Practitioner Pseudonym'),
                  TextFormField(
                    controller: _pseudonymController,
                    decoration: _inputDecoration('e.g., TherapistMR'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Pseudonym cannot be empty'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  
                  _buildLabel('Primary Therapy Track'),
                  DropdownButtonFormField<String>(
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
                        child: Text('Mindfulness Meditation'),
                      ),
                    ],
                    onChanged: (val) {
                      if(val != null )setState(() => _selectedCategory = val);
                    },
                  ),
                  const SizedBox(height: 18),

                  _buildLabel('Specialty'),
                  TextFormField(
                    controller:
                    _specialtyController,
                    decoration:
                    _inputDecoration('e.g., CBT & Anxiety Management'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                          ?'Please enter your specialty'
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
                                initialValue: _availability,
                                decoration: _inputDecoration(''),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Available today',
                                    child: Text('Available today'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Next Available: Tomorrow',
                                    child: Text('Tomorrow'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Available this week ',
                                    child: Text('This Week'),
                                  ),
                                ],
                                onChanged: (val){
                                  if(val != null) {
                                    setState (() => _availability = val);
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget? appBar({required Color backgroundColor, required Color surfaceTintColor, required Text title, required PreferredSize bottom}) {}

  _buildLabel(String s) {}

  InputDecoration? _inputDecoration(String s) {}

  _formatChip(String s, String t, IconData chat_bubble_outline) {}

  }