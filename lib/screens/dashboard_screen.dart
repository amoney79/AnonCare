import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';
import 'admin_login_dialog.dart';
import 'create_program_screen.dart';
import 'program_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  final UserProfile userProfile;
  final AppStateRepository repository;
  final ValueChanged<String> onSelectTherapy;

  const DashboardScreen({
    super.key,
    required this.userProfile,
    required this.repository,
    required this.onSelectTherapy,
  });

  void _openCreateProgram(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateProgramScreen(
          repository: repository,
          authorPseudonym: userProfile.pseudonym,
          onCreated: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _openProgramDetail(BuildContext context, SelfGuidedProgram program) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProgramDetailScreen(
          program: program,
          repository: repository,
        ),
      ),
    );
  }

  void _handleAdminAction(BuildContext context) {
    if (repository.isAdminLoggedIn) {
      Navigator.pushNamed(context, '/admin');
    } else {
      showAdminLoginDialog(
        context,
        repository,
            () => Navigator.pushNamed(context, '/admin'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: repository,
          builder: (context, _) {
            final admin = repository.currentAdmin;

            return Column(
              children: [
                // Top Navigation Bar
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFE0E7FF),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    getAvatarEmoji(userProfile.avatar),
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Welcome back, ${userProfile.pseudonym}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Row(
                                        children: [
                                          Icon(Icons.shield_outlined,
                                              size: 13, color: Color(0xFF64748B)),
                                          SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Protected & Anonymous',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Top Action Bar: Register as Therapist + Admin Button
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              TextButton.icon(
                                onPressed: () => Navigator.pushNamed(
                                    context, '/therapist-register'),
                                icon: const Icon(Icons.person_add_alt_1_outlined,
                                    size: 18),
                                label: const Text('Register Therapist'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF4F46E5),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _handleAdminAction(context),
                                icon: const Icon(
                                    Icons.admin_panel_settings_outlined,
                                    size: 18),
                                label: Text(
                                  admin != null
                                      ? admin.pseudonym
                                      : 'Admin Console',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4F46E5),
                                  side: const BorderSide(
                                      color: Color(0xFFC7D2FE)),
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

                // Body Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Live Quick Stats
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth > 650;
                                final stats = [
                                  _buildStatCard(
                                    'Sessions This Month',
                                    '${repository.sessionsCompleted}',
                                    const Color(0xFF16A34A),
                                  ),
                                  _buildStatCard(
                                    'Current Streak',
                                    '${repository.streakDays} ${repository.streakDays == 1 ? 'day' : 'days'}',
                                    const Color(0xFFEA580C),
                                  ),
                                  _buildStatCard(
                                    'Resources Saved',
                                    '${repository.savedResourcesCount}',
                                    const Color(0xFF2563EB),
                                  ),
                                ];
                                if (isWide) {
                                  return Row(
                                    children: stats
                                        .map((s) => Expanded(
                                      child: Padding(
                                        padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 6),
                                        child: s,
                                      ),
                                    ))
                                        .toList(),
                                  );
                                }
                                return Column(
                                  children: stats
                                      .map((s) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: 12),
                                    child: s,
                                  ))
                                      .toList(),
                                );
                              },
                            ),
                            const SizedBox(height: 32),

                            // Find Support Grid
                            const Text(
                              'Find Support',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Choose a therapy type that matches your needs, or join/create a peer support group.',
                              style: TextStyle(
                                  fontSize: 15, color: Color(0xFF475569)),
                            ),
                            const SizedBox(height: 20),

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
                                    mainAxisExtent: 148,
                                  ),
                                  itemCount: kTherapyOptions.length,
                                  itemBuilder: (context, index) {
                                    final therapy = kTherapyOptions[index];
                                    final availableCount = therapy.id == 'peer'
                                        ? repository.allPeerGroups.length
                                        : repository
                                        .getTherapistsByCategory(therapy.id)
                                        .length;

                                    return InkWell(
                                      onTap: () => onSelectTherapy(therapy.id),
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(
                                          color: therapy.lightColor,
                                          borderRadius:
                                          BorderRadius.circular(14),
                                          border: Border.all(
                                              color: therapy.borderColor),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: therapy.color,
                                                borderRadius:
                                                BorderRadius.circular(12),
                                              ),
                                              child: Icon(therapy.icon,
                                                  color: Colors.white,
                                                  size: 24),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                    children: [
                                                      Text(
                                                        therapy.name,
                                                        style: const TextStyle(
                                                          fontSize: 17,
                                                          fontWeight:
                                                          FontWeight.w600,
                                                          color:
                                                          Color(0xFF0F172A),
                                                        ),
                                                      ),
                                                      Container(
                                                        padding:
                                                        const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 8,
                                                            vertical: 2),
                                                        decoration:
                                                        BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius:
                                                          BorderRadius
                                                              .circular(
                                                              999),
                                                        ),
                                                        child: Text(
                                                          '$availableCount available',
                                                          style:
                                                          const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                            FontWeight.w600,
                                                            color: Color(
                                                                0xFF475569),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    therapy.fullName,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: Color(0xFF64748B),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    therapy.description,
                                                    maxLines: 2,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: Color(0xFF475569),
                                                    ),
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

                            // Self-Guided Programs Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Self-Guided Programs',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _openCreateProgram(context),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Create Program (Min 6 Steps)'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF4F46E5),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            if (repository.allSelfGuidedPrograms.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFFE2E8F0)),
                                ),
                                child: const Column(
                                  children: [
                                    Text(
                                      'No self-guided programs created yet',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Tap "Create Program" to build a 6+ module self-guided wellness track with therapeutic exercises.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                              )
                            else
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final isWide = constraints.maxWidth > 700;
                                  final cards = repository.allSelfGuidedPrograms
                                      .map((p) => _buildProgramCard(context, p))
                                      .toList();
                                  if (isWide) {
                                    return Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: cards
                                          .map((c) => SizedBox(
                                        width: (constraints.maxWidth -
                                            24) /
                                            3,
                                        child: c,
                                      ))
                                          .toList(),
                                    );
                                  }
                                  return Column(
                                    children: cards
                                        .map((c) => Padding(
                                      padding: const EdgeInsets.only(
                                          bottom: 12),
                                      child: c,
                                    ))
                                        .toList(),
                                  );
                                },
                              ),
                            const SizedBox(height: 32),

                            // Safety Reminder
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.shield_outlined,
                                      color: Color(0xFF475569), size: 24),
                                  SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Your Privacy & Safety',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          '• All sessions are end-to-end encrypted\n'
                                              '• Your real identity is protected with ephemeral IDs\n'
                                              '• Active moderation ensures a safe environment\n'
                                              '• Anonymous or tokenized payment options available',
                                          style: TextStyle(
                                            fontSize: 14,
                                            height: 1.6,
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                      ],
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
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color iconColor) {
    return Container(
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
                label,
                style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
              ),
              Icon(Icons.trending_up, size: 18, color: iconColor),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgramCard(BuildContext context, SelfGuidedProgram program) {
    final isDone = program.completedModules >= program.totalModules;

    return InkWell(
      onTap: () => _openProgramDetail(context, program),
      borderRadius: BorderRadius.circular(14),
      child: Container(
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
                Expanded(
                  child: Text(
                    program.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${program.totalModules} Steps',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4F46E5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${program.completedModules} / ${program.totalModules} modules completed • By ${program.authorPseudonym}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: program.progress,
                minHeight: 8,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isDone ? const Color(0xFF16A34A) : const Color(0xFF4F46E5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isDone ? 'Completed ✓' : 'Open Program & Exercises →',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: isDone
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF4F46E5),
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 13, color: Color(0xFF4F46E5)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
