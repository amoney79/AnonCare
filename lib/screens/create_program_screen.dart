import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class CreateProgramScreen extends StatefulWidget {
  final AppStateRepository repository;
  final String authorPseudonym;
  final VoidCallback onCreated;

  const CreateProgramScreen({
    super.key,
    required this.repository,
    this.authorPseudonym = 'Licensed Practitioner',
    required this.onCreated,
  });

  @override
  State<CreateProgramScreen> createState() => _CreateProgramScreenState();
}

class _CreateProgramScreenState extends State<CreateProgramScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedCategory = 'cbt';
  int _totalModulesCount = 6; // Minimum 6 steps

  late List<TextEditingController> _moduleTitleControllers;
  late List<TextEditingController> _moduleContentControllers;
  late List<TextEditingController> _modulePromptControllers;

  @override
  void initState() {
    super.initState();
    _initModuleControllers(_totalModulesCount);
  }

  void _initModuleControllers(int count) {
    _moduleTitleControllers =
        List.generate(count, (i) => TextEditingController());
    _moduleContentControllers =
        List.generate(count, (i) => TextEditingController());
    _modulePromptControllers =
        List.generate(count, (i) => TextEditingController());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    for (var c in _moduleTitleControllers) {
      c.dispose();
    }
    for (var c in _moduleContentControllers) {
      c.dispose();
    }
    for (var c in _modulePromptControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _updateModuleCount(int newCount) {
    if (newCount < 6) return;
    setState(() {
      _totalModulesCount = newCount;
      _initModuleControllers(newCount);
    });
  }

  void _autoFillSampleContent() {
    _titleController.text = '6-Week Grounding & Resilience Track';
    _descriptionController.text =
    'An evidence-based self-guided program targeting acute distress, intrusive thoughts, and emotional regulation.';

    final sampleTitles = [
      'Step 1: Cognitive Awareness & Triggers',
      'Step 2: Somatic Grounding & Breath Control',
      'Step 3: Challenging Distortion Patterns',
      'Step 4: Radical Acceptance Protocols',
      'Step 5: Behavioral Exposure Exercises',
      'Step 6: Personal Relapse Prevention Plan',
    ];

    final sampleContents = [
      'Identify daily emotional triggers and record your initial baseline reactions.',
      'Practice 4-7-8 diaphragmatic breathing twice daily to soothe nervous system arousal.',
      'Question unhelpful automatic thoughts using objective evidence checklists.',
      'Learn DBT radical acceptance skills for situations outside your control.',
      'Perform structured micro-exposure tasks to build confidence and distress tolerance.',
      'Develop your personalized 3-part crisis prevention plan and self-care schedule.',
    ];

    final samplePrompts = [
      'What specific situation triggered your stress today?',
      'How did your body feel after completing the 4-7-8 breathing practice?',
      'List one piece of objective proof against your negative thought.',
      'What reality are you practicing accepting today without judgment?',
      'Describe how you felt immediately after completing your exposure task.',
      'Who will you contact if your anxiety score exceeds 7/10?',
    ];

    for (int i = 0; i < _totalModulesCount; i++) {
      if (i < sampleTitles.length) {
        _moduleTitleControllers[i].text = sampleTitles[i];
        _moduleContentControllers[i].text = sampleContents[i];
        _modulePromptControllers[i].text = samplePrompts[i];
      } else {
        _moduleTitleControllers[i].text = 'Step ${i + 1}: Core Skill Practice';
        _moduleContentControllers[i].text =
        'Detailed therapeutic content and daily practical exercise for Step ${i + 1}.';
        _modulePromptControllers[i].text =
        'Write your reflections for Step ${i + 1}.';
      }
    }
    setState(() {});
  }

  void _submitProgram() {
    if (!_formKey.currentState!.validate()) return;

    final modules = List<ProgramModuleItem>.generate(_totalModulesCount, (i) {
      final title = _moduleTitleControllers[i].text.trim().isEmpty
          ? 'Step ${i + 1}: Module Title'
          : _moduleTitleControllers[i].text.trim();
      final content = _moduleContentControllers[i].text.trim().isEmpty
          ? 'Core therapeutic exercise content for step ${i + 1}.'
          : _moduleContentControllers[i].text.trim();
      final prompt = _modulePromptControllers[i].text.trim();

      return ProgramModuleItem(
        stepIndex: i + 1,
        title: title,
        content: content,
        reflectionPrompt: prompt,
      );
    });

    final newProgram = SelfGuidedProgram(
      id: 'prog_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      authorPseudonym: widget.authorPseudonym,
      therapyCategory: _selectedCategory,
      totalModules: _totalModulesCount,
      completedModules: 0,
      modules: modules,
      createdAt: DateTime.now(),
    );

    widget.repository.createProgram(newProgram);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Published program "${newProgram.title}" with $_totalModulesCount complete modules!',
        ),
        backgroundColor: const Color(0xFF16A34A),
      ),
    );

    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Create Self-Guided Program',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _autoFillSampleContent,
            icon: const Icon(Icons.auto_awesome, size: 16),
            label: const Text('Pre-fill Sample'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Therapist Studio — Build Clinical Track',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Construct a structured multi-module self-guided program. Program guidelines require a minimum of 6 modules.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 24),

                  // Program Details Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Program Title'),
                        TextFormField(
                          controller: _titleController,
                          decoration: _inputDecoration(
                              'e.g., 6-Step Mindfulness & Stress Reset'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Title required'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('Therapy Track Category'),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: _inputDecoration(''),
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
                        const SizedBox(height: 16),

                        _buildLabel('Program Overview & Description'),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          decoration: _inputDecoration(
                              'Summarize the therapeutic goals and target outcomes...'),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Number of Modules (Min 6):',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    'Select step depth for full track.',
                                    style: TextStyle(
                                        fontSize: 12, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                            DropdownButton<int>(
                              value: _totalModulesCount,
                              items: const [6, 7, 8, 9, 10, 12]
                                  .map((n) => DropdownMenuItem(
                                value: n,
                                child: Text('$n Modules'),
                              ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) _updateModuleCount(val);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Module Content Editor ($_totalModulesCount Steps)',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _totalModulesCount >= 6 ? '✓ Minimum 6' : 'Need 6+',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Dynamic Form for ALL 6+ Modules
                  ...List.generate(_totalModulesCount, (index) {
                    final stepNum = index + 1;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4F46E5),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$stepNum',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Step $stepNum Details',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          _buildLabel('Step $stepNum Title'),
                          TextFormField(
                            controller: _moduleTitleControllers[index],
                            decoration: _inputDecoration(
                                'e.g., Step $stepNum: Title & Objective'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Step $stepNum title required'
                                : null,
                          ),
                          const SizedBox(height: 12),

                          _buildLabel('Step $stepNum Guidance & Content'),
                          TextFormField(
                            controller: _moduleContentControllers[index],
                            maxLines: 3,
                            decoration: _inputDecoration(
                                'Enter detailed instructions, therapeutic guidance, or practice exercise...'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Step $stepNum content required'
                                : null,
                          ),
                          const SizedBox(height: 12),

                          _buildLabel('Reflection Prompt for Client (Optional)'),
                          TextFormField(
                            controller: _modulePromptControllers[index],
                            decoration: _inputDecoration(
                                'Question or prompt for user journaling...'),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _submitProgram,
                    icon: const Icon(Icons.publish, size: 20),
                    label: Text(
                      'Publish $_totalModulesCount-Module Program',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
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
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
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
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF4F46E5), width: 1.5),
      ),
    );
  }
}
