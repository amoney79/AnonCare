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

  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    throw UnimplementedError();
  }

  }