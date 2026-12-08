import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class ProgramDetailScreen extends StatefulWidget {
  final SelfGuidedProgram program;
  final AppStateRepository repository;

  const ProgramDetailScreen({
    super.key,
    required this.program,
    required this.repository,
  });

  @override
  State<ProgramDetailScreen> createState() => _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends State<ProgramDetailScreen> {
  final Map<int, TextEditingController> _journalControllers = {};
  int _activeStepIndex = 1;

  @override
  void initState() {
    super.initState();
    for (var m in widget.program.modules) {
      _journalControllers[m.stepIndex] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (var c in _journalControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        // Fetch current live program from repo
        final liveProgram = widget.repository.allPrograms.firstWhere(
              (p) => p.id == widget.program.id,
          orElse: () => widget.program,
        );

        final modules = liveProgram.modules.isNotEmpty
            ? liveProgram.modules
            : List.generate(
          liveProgram.totalModules,
              (i) => ProgramModuleItem(
            stepIndex: i + 1,
            title: 'Step ${i + 1}: Module Title',
            content:
            'Therapeutic guidance and practice exercise content for step ${i + 1}.',
            reflectionPrompt: 'Write your notes for step ${i + 1}.',
            isCompleted: i < liveProgram.completedModules,
          ),
        );

        final activeModule = modules.firstWhere(
              (m) => m.stepIndex == _activeStepIndex,
          orElse: () => modules.first,
        );

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: Text(
              liveProgram.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Program Header & Progress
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Track Progress: ${liveProgram.completedModules} / ${liveProgram.totalModules} Steps Completed',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: liveProgram.isDone
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  liveProgram.isDone
                                      ? 'Completed ✓'
                                      : 'In Progress',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: liveProgram.isDone
                                        ? const Color(0xFF16A34A)
                                        : const Color(0xFF4F46E5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: liveProgram.progress,
                              minHeight: 10,
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                liveProgram.isDone
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF4F46E5),
                              ),
                            ),
                          ),
                          if (liveProgram.description.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              liveProgram.description,
                              style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: Color(0xFF475569)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Module Selector Tabs / Step Chips
                    const Text(
                      'All Modules & Exercises:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: modules.map((m) {
                          final isActive = m.stepIndex == _activeStepIndex;
                          final isStepDone = m.isCompleted ||
                              m.stepIndex <= liveProgram.completedModules;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isStepDone)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 4),
                                      child: Icon(Icons.check,
                                          size: 14, color: Color(0xFF16A34A)),
                                    ),
                                  Text('Step ${m.stepIndex}'),
                                ],
                              ),
                              selected: isActive,
                              selectedColor: const Color(0xFFEEF2FF),
                              onSelected: (_) =>
                                  setState(() => _activeStepIndex = m.stepIndex),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Active Module Viewer Card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4F46E5),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${activeModule.stepIndex}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  activeModule.title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 16),

                          const Text(
                            'Therapeutic Guidance & Exercise:',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF312E81),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activeModule.content,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.6,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (activeModule.reflectionPrompt.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.edit_note,
                                          color: Color(0xFF4F46E5), size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          activeModule.reflectionPrompt,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _journalControllers[
                                    activeModule.stepIndex],
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      hintText:
                                      'Write your personal reflection or exercise notes here...',
                                      hintStyle: const TextStyle(
                                          color: Color(0xFF94A3B8)),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(10),
                                        borderSide: const BorderSide(
                                            color: Color(0xFFCBD5E1)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                widget.repository.completeSpecificModule(
                                  liveProgram.id,
                                  activeModule.stepIndex,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Step ${activeModule.stepIndex} marked as completed!',
                                    ),
                                    backgroundColor: const Color(0xFF16A34A),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.check_circle, size: 20),
                              label: Text(
                                'Mark Step ${activeModule.stepIndex} Complete',
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
