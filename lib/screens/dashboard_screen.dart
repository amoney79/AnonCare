import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class DashboardScreen extends StatefulWidget {
  final UserProfile userProfile;
  final SupabaseService service;
  final ValueChanged<String> onSelectTherapy;

  const DashboardScreen({
    super.key,
    required this.userProfile,
    required this.service,
    required this.onSelectTherapy,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<List<SelfGuidedProgram>> _programsFuture;

  @override
  void initState() {
    super.initState();
    _programsFuture = widget.service.fetchSelfGuidedPrograms();
  }

  void _openProgramViewer(SelfGuidedProgram program) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        builder: (_, scrollController) => ListenableBuilder(
          listenable: widget.service,
          builder: (context, _) {
            final completed =
                widget.service.programCompletedSteps[program.id] ?? 0;

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    program.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Authored by ${program.therapistPseudonym} • ${program.steps.length} Steps',
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF64748B)),
                  ),
                  const Divider(height: 24),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: program.steps.length,
                      itemBuilder: (_, idx) {
                        final step = program.steps[idx];
                        final isStepDone = idx < completed;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isStepDone
                                ? const Color(0xFFF0FDF4)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isStepDone
                                  ? const Color(0xFFBBF7D0)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Step ${step.stepNumber}: ${step.title}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (isStepDone)
                                    const Icon(Icons.check_circle,
                                        color: Color(0xFF16A34A), size: 20),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                step.content,
                                style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: Color(0xFF334155)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (completed < program.steps.length)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => widget.service
                            .markProgramStepCompleted(
                            program.id, program.steps.length),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                            'Mark Step ${completed + 1} of ${program.steps.length} Complete'),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.service,
          builder: (context, _) {
            return Column(
              children: [
                // Top Header Bar with "Register as Therapist" next to "Admin"
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border:
                    Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE0E7FF),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  getAvatarEmoji(widget.userProfile.avatar),
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Welcome back, ${widget.userProfile.pseudonym}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const Row(
                                    children: [
                                      Icon(Icons.shield_outlined,
                                          size: 13, color: Color(0xFF64748B)),
                                      SizedBox(width: 4),
                                      Text(
                                        'Protected & Anonymous',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),

                          // Register as Therapist + Admin Button right next to it
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => Navigator.pushNamed(
                                    context, '/therapist-register'),
                                icon: const Icon(
                                    Icons.person_add_alt_1_outlined,
                                    size: 16),
                                label: const Text('Register as Therapist'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4F46E5),
                                  side: const BorderSide(
                                      color: Color(0xFFC7D2FE)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () => Navigator.pushNamed(
                                    context, '/admin-signin'),
                                icon: const Icon(
                                    Icons.admin_panel_settings_outlined,
                                    size: 16),
                                label: const Text('Admin'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F172A),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Main Scrollable Body
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Quick Stats
                            Row(
                              children: [
                                Expanded(
                                  child: _statCard(
                                    'Sessions This Month',
                                    '${widget.service.sessionsCompleted}',
                                    const Color(0xFF16A34A),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _statCard(
                                    'Current Streak',
                                    '${widget.service.streakDays} days',
                                    const Color(0xFFEA580C),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _statCard(
                                    'Resources Saved',
                                    '${widget.service.savedMessageIds.length}',
                                    const Color(0xFF2563EB),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),

                            // Find Support Categories
                            const Text(
                              'Find Support',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth > 700;
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: isWide ? 2 : 1,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    mainAxisExtent: 140,
                                  ),
                                  itemCount: kTherapyOptions.length,
                                  itemBuilder: (context, index) {
                                    final t = kTherapyOptions[index];
                                    return InkWell(
                                      onTap: () => widget.onSelectTherapy(t.id),
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(
                                          color: t.lightColor,
                                          borderRadius:
                                          BorderRadius.circular(14),
                                          border:
                                          Border.all(color: t.borderColor),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: t.color,
                                                borderRadius:
                                                BorderRadius.circular(12),
                                              ),
                                              child: Icon(t.icon,
                                                  color: Colors.white),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    t.name,
                                                    style: const TextStyle(
                                                      fontSize: 17,
                                                      fontWeight:
                                                      FontWeight.w600,
                                                    ),
                                                  ),
                                                  Text(
                                                    t.fullName,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: Color(0xFF64748B),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    t.description,
                                                    maxLines: 2,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 13),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 32),

                            // Therapist-Created Self-Guided Programs
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Therapist Self-Guided Programs',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setState(() {
                                    _programsFuture = widget.service
                                        .fetchSelfGuidedPrograms();
                                  }),
                                  icon: const Icon(Icons.refresh),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            FutureBuilder<List<SelfGuidedProgram>>(
                              future: _programsFuture,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                      child: CircularProgressIndicator());
                                }
                                final programs = snapshot.data ?? [];
                                if (programs.isEmpty) {
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: const Color(0xFFE2E8F0)),
                                    ),
                                    child: const Text(
                                      'No therapist self-guided programs published yet. Therapists can create 6+ step programs from the Therapist Portal.',
                                      textAlign: TextAlign.center,
                                      style:
                                      TextStyle(color: Color(0xFF64748B)),
                                    ),
                                  );
                                }

                                return Column(
                                  children: programs.map((p) {
                                    final done = widget.service
                                        .programCompletedSteps[p.id] ??
                                        0;
                                    final progress = p.steps.isEmpty
                                        ? 0.0
                                        : done / p.steps.length;

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                            color: const Color(0xFFE2E8F0)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                p.title,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              Text(
                                                'By ${p.therapistPseudonym}',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: Color(0xFF4F46E5),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '$done / ${p.steps.length} steps completed',
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF64748B)),
                                          ),
                                          const SizedBox(height: 10),
                                          LinearProgressIndicator(
                                            value: progress,
                                            minHeight: 7,
                                            backgroundColor:
                                            const Color(0xFFE2E8F0),
                                          ),
                                          const SizedBox(height: 10),
                                          TextButton(
                                            onPressed: () =>
                                                _openProgramViewer(p),
                                            child: const Text(
                                                'Open Step-by-Step Content →'),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Flexible(
                child: Text(
                  label,
                  style:
                  const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
              ),
              Icon(Icons.trending_up, size: 16, color: iconColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}