import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class TherapistPortalScreen extends StatefulWidget {
  final Therapist therapist;
  final SupabaseService service;

  const TherapistPortalScreen({
    super.key,
    required this.therapist,
    required this.service,
  });

  @override
  State<TherapistPortalScreen> createState() => _TherapistPortalScreenState();
}

class _TherapistPortalScreenState extends State<TherapistPortalScreen> {
  final _programFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  int _stepCount = 6; // Enforced minimum of 6 steps
  late List<TextEditingController> _stepTitleControllers;
  late List<TextEditingController> _stepContentControllers;
  bool _isSavingProgram = false;

  @override
  void initState() {
    super.initState();
    _initStepControllers(_stepCount);
  }

  void _initStepControllers(int count) {
    _stepTitleControllers =
        List.generate(count, (_) => TextEditingController());
    _stepContentControllers =
        List.generate(count, (_) => TextEditingController());
  }

  void _updateStepCount(int newCount) {
    if (newCount < 6) return; // Hard minimum of 6 steps
    setState(() {
      if (newCount > _stepCount) {
        for (int i = _stepCount; i < newCount; i++) {
          _stepTitleControllers.add(TextEditingController());
          _stepContentControllers.add(TextEditingController());
        }
      } else {
        for (int i = _stepCount - 1; i >= newCount; i--) {
          _stepTitleControllers[i].dispose();
          _stepContentControllers[i].dispose();
          _stepTitleControllers.removeAt(i);
          _stepContentControllers.removeAt(i);
        }
      }
      _stepCount = newCount;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (final c in _stepTitleControllers) {
      c.dispose();
    }
    for (final c in _stepContentControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _publishProgram() async {
    if (!_programFormKey.currentState!.validate()) return;

    setState(() => _isSavingProgram = true);
    try {
      final steps = List.generate(_stepCount, (i) {
        return ProgramStepItem(
          stepNumber: i + 1,
          title: _stepTitleControllers[i].text.trim(),
          content: _stepContentControllers[i].text.trim(),
        );
      });

      await widget.service.createSelfGuidedProgram(
        therapist: widget.therapist,
        title: _titleController.text.trim(),
        category: widget.therapist.therapyCategory,
        steps: steps,
      );

      if (!mounted) return;
      _titleController.clear();
      for (final c in _stepTitleControllers) {
        c.clear();
      }
      for (final c in _stepContentControllers) {
        c.clear();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Published $_stepCount-step Self-Guided Program to clients!'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error publishing program: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSavingProgram = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.therapist;
    final isApproved = t.verificationStatus == VerificationStatus.approved;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('Therapist Portal • ${t.pseudonym}'),
        actions: [
          if (isApproved)
            TextButton.icon(
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/session',
                  arguments: {
                    'profile': UserProfile(
                      id: t.id,
                      pseudonym: t.pseudonym,
                      avatar: 'owl',
                    ),
                    'therapyType': t.therapyCategory,
                    'therapist': t,
                    'sessionFormat': 'video',
                  },
                );
              },
              icon: const Icon(Icons.video_call_outlined),
              label: const Text('Open Live Room'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Verification Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isApproved
                        ? const Color(0xFFF0FDF4)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isApproved
                          ? const Color(0xFFBBF7D0)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isApproved
                            ? Icons.verified_outlined
                            : Icons.hourglass_top_outlined,
                        color: isApproved
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isApproved
                              ? 'Verified & Approved: Your profile (${t.pseudonym}) is live to clients.'
                              : 'Verification Status: ${t.verificationStatus.name.toUpperCase()}. Admin must complete manual government verification before you appear to clients.',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Self-Guided Program Builder (Minimum 6 Steps)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Form(
                    key: _programFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Create Self-Guided Program (Minimum 6 Steps)',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'All selected steps require a title and full therapeutic content before publishing.',
                          style:
                          TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 20),

                        TextFormField(
                          controller: _titleController,
                          decoration: InputDecoration(
                            labelText: 'Program Title',
                            hintText:
                            'e.g., 6-Step Cognitive Restructuring Workbook',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Program title is required'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Step Count Selector (Minimum 6)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Number of Steps (Min 6):',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                              ),
                            ),
                            DropdownButton<int>(
                              value: _stepCount,
                              items: [6, 7, 8, 10, 12]
                                  .map(
                                    (n) => DropdownMenuItem(
                                  value: n,
                                  child: Text('$n Steps'),
                                ),
                              )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) _updateStepCount(val);
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 28),

                        // Dynamically Render All 6+ Step Content Editors
                        ...List.generate(_stepCount, (index) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 18),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border:
                              Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Step ${index + 1} of $_stepCount',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF4F46E5),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _stepTitleControllers[index],
                                  decoration: InputDecoration(
                                    labelText: 'Step ${index + 1} Title',
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Step ${index + 1} title is required'
                                      : null,
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _stepContentControllers[index],
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    labelText:
                                    'Step ${index + 1} Therapeutic Exercise / Content',
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  validator: (v) => (v == null ||
                                      v.trim().isEmpty)
                                      ? 'Step ${index + 1} content must be added'
                                      : null,
                                ),
                              ],
                            ),
                          );
                        }),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed:
                            _isSavingProgram ? null : _publishProgram,
                            icon: const Icon(Icons.publish_outlined),
                            label: Text(
                              _isSavingProgram
                                  ? 'Publishing...'
                                  : 'Publish All $_stepCount Steps to Clients',
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4F46E5),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}