import 'package:flutter/foundation.dart';
import '../models/app_models.dart';
import 'supabase_service.dart';

class AppStateRepository extends ChangeNotifier {
  final List<Therapist> _therapists = [];
  final List<PeerGroup> _peerGroups = [];
  final List<SelfGuidedProgram> _programs = [];
  final Map<String, List<ChatMessage>> _sessionThreads = {};

  AdminProfile? _currentAdmin;

  // App Access Controls
  bool _allowNewUserSignups = true;
  bool _allowTherapistApplications = true;
  bool _allowPeerCircles = true;
  bool _maintenanceMode = false;

  int _sessionsCompleted = 0;
  int _streakDays = 0;
  int _savedResourcesCount = 0;

  AppStateRepository() {
    _seedDefaultData();
  }

  void _seedDefaultData() {
    // Default Approved Therapists
    _therapists.addAll([
      Therapist(
        id: 'therapist_cbt_1',
        legalName: 'Dr. Sarah Jenkins',
        email: 'sarah.jenkins@anoncare.org',
        licenseNumber: 'PSY-US-2024-9102',
        passportPhotoRef: 'https://images.unsplash.com/photo-1559839734-2b71ea197ec2?w=400',
        govtVerified: true,
        verificationStatus: VerificationStatus.approved,
        pseudonym: 'Dr. MindfulCBT',
        therapyCategory: 'cbt',
        specialty: 'CBT & Panic Disorder Specialist',
        experience: '9 years',
        rating: 4.9,
        reviews: 38,
        availability: 'Available today',
        sessionTypes: ['chat', 'audio', 'video'],
        bio: 'Specializing in evidence-based Cognitive Behavioral Therapy for anxiety, trauma, and mood regulation.',
      ),
      Therapist(
        id: 'therapist_dbt_1',
        legalName: 'Dr. Marcus Vance',
        email: 'marcus.vance@anoncare.org',
        licenseNumber: 'LCSW-CA-2023-4410',
        passportPhotoRef: 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?w=400',
        govtVerified: true,
        verificationStatus: VerificationStatus.approved,
        pseudonym: 'Therapist Vance',
        therapyCategory: 'dbt',
        specialty: 'DBT & Emotional Regulation',
        experience: '7 years',
        rating: 4.8,
        reviews: 24,
        availability: 'Available today',
        sessionTypes: ['chat', 'audio', 'video'],
        bio: 'Guiding individuals through Dialectical Behavior Therapy skill building, distress tolerance, and interpersonal effectiveness.',
      ),
    ]);

    // Default Peer Groups
    _peerGroups.addAll([
      const PeerGroup(
        id: 'peer_1',
        name: 'Evening Grounding Circle',
        createdBy: 'River',
        members: 6,
        nextSession: 'Today at 7:00 PM',
        description: 'Anonymous peer circle focused on daily mindfulness, anxiety reset, and mutual support.',
      ),
      const PeerGroup(
        id: 'peer_2',
        name: 'Work Stress & Burnout Support',
        createdBy: 'Phoenix',
        members: 12,
        nextSession: 'Tomorrow at 6:30 PM',
        description: 'Sharing strategies for workplace stress, boundary setting, and preventing emotional exhaustion.',
      ),
    ]);

    // Default 6-Step Self-Guided Program
    _programs.add(
      SelfGuidedProgram(
        id: 'program_cbt_mastery',
        title: '6-Step CBT Anxiety & Thought Reset',
        description: 'Comprehensive 6-module Cognitive Behavioral track designed by licensed practitioners.',
        authorPseudonym: 'Dr. MindfulCBT',
        therapyCategory: 'cbt',
        totalModules: 6,
        completedModules: 0,
        createdAt: DateTime.now(),
        modules: [
          const ProgramModuleItem(
            stepIndex: 1,
            title: 'Module 1: Identifying Cognitive Distortions',
            content: 'Learn to recognize automatic negative thoughts (ANTs), catastrophizing, and black-and-white thinking patterns.',
            reflectionPrompt: 'Write down 2 automatic thoughts you experienced today.',
          ),
          const ProgramModuleItem(
            stepIndex: 2,
            title: 'Module 2: The Thought-Emotion Connection',
            content: 'Understand how thoughts trigger physical sensations and emotional responses in the body.',
            reflectionPrompt: 'Map out how a recent stressful thought affected your body.',
          ),
          const ProgramModuleItem(
            stepIndex: 3,
            title: 'Module 3: Evidence Testing & Fact Checking',
            content: 'Practice questioning negative predictions by analyzing real objective evidence for and against your thoughts.',
            reflectionPrompt: 'What is the actual realistic likelihood of your fear happening?',
          ),
          const ProgramModuleItem(
            stepIndex: 4,
            title: 'Module 4: Cognitive Reframing Techniques',
            content: 'Formulate balanced, compassionate alternative statements to replace unhelpful thoughts.',
            reflectionPrompt: 'Write a reframed version of your most frequent worry.',
          ),
          const ProgramModuleItem(
            stepIndex: 5,
            title: 'Module 5: Somatic & Behavioral Exposure',
            content: 'Gradually face anxiety-provoking triggers using controlled breathing and progressive muscle relaxation.',
            reflectionPrompt: 'List one small action step you can take despite feeling anxious.',
          ),
          const ProgramModuleItem(
            stepIndex: 6,
            title: 'Module 6: Long-term Maintenance Plan',
            content: 'Consolidate your CBT toolkit and build an action plan for relapse prevention and long-term resilience.',
            reflectionPrompt: 'Summarize your 3 top coping strategies learned in this program.',
          ),
        ],
      ),
    );
  }

  // Access Control Getters
  bool get allowNewUserSignups => _allowNewUserSignups;
  bool get allowTherapistApplications => _allowTherapistApplications;
  bool get allowPeerCircles => _allowPeerCircles;
  bool get maintenanceMode => _maintenanceMode;

  void setAllowNewUserSignups(bool val) {
    _allowNewUserSignups = val;
    notifyListeners();
  }

  void setAllowTherapistApplications(bool val) {
    _allowTherapistApplications = val;
    notifyListeners();
  }

  void setAllowPeerCircles(bool val) {
    _allowPeerCircles = val;
    notifyListeners();
  }

  void setMaintenanceMode(bool val) {
    _maintenanceMode = val;
    notifyListeners();
  }

  // Admin Profile & Auth
  AdminProfile? get currentAdmin => _currentAdmin;
  bool get isAdminLoggedIn => _currentAdmin != null;

  void loginAdmin({required String realName, required String email}) {
    _currentAdmin = AdminProfile(
      realName: realName.trim(),
      email: email.trim(),
      loggedInAt: DateTime.now(),
    );
    notifyListeners();
  }

  void logoutAdmin() {
    _currentAdmin = null;
    notifyListeners();
  }

  // General Getters
  List<Therapist> get allTherapists => List.unmodifiable(_therapists);
  List<PeerGroup> get allPeerGroups => List.unmodifiable(_peerGroups);
  List<SelfGuidedProgram> get allPrograms => List.unmodifiable(_programs);
  List<SelfGuidedProgram> get allSelfGuidedPrograms => List.unmodifiable(_programs);

  int get sessionsCompleted => _sessionsCompleted;
  int get streakDays => _streakDays;
  int get savedResourcesCount => _savedResourcesCount;

  // --- Therapists ---
  List<Therapist> getTherapistsByCategory(String category) {
    return getApprovedTherapistsByCategory(category);
  }

  List<Therapist> getApprovedTherapistsByCategory(String category) {
    return _therapists
        .where((t) =>
    t.therapyCategory == category &&
        t.verificationStatus == VerificationStatus.approved)
        .toList();
  }

  Therapist? findTherapistByEmail(String email) {
    final search = email.trim().toLowerCase();
    try {
      return _therapists.firstWhere(
            (t) => t.email.toLowerCase() == search,
      );
    } catch (_) {
      return null;
    }
  }

  void registerTherapist(Therapist therapist) {
    _therapists.insert(0, therapist);
    SupabaseService.instance.syncTherapist(therapist);
    notifyListeners();
  }

  void toggleGovtVerification(String therapistId, bool verified) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(govtVerified: verified);
    SupabaseService.instance.syncTherapist(_therapists[index]);
    notifyListeners();
  }

  void approveTherapist(String therapistId) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(
      verificationStatus: VerificationStatus.approved,
      rejectionReason: null,
    );
    SupabaseService.instance.syncTherapist(_therapists[index]);
    notifyListeners();
  }

  void rejectTherapist(String therapistId, String reason) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(
      verificationStatus: VerificationStatus.rejected,
      rejectionReason: reason,
    );
    SupabaseService.instance.syncTherapist(_therapists[index]);
    notifyListeners();
  }

  void resetTherapistToPending(String therapistId) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(
      verificationStatus: VerificationStatus.pending,
    );
    SupabaseService.instance.syncTherapist(_therapists[index]);
    notifyListeners();
  }

  void rateTherapist(String therapistId, double newRating) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    final current = _therapists[index];
    final totalScore = (current.rating * current.reviews) + newRating;
    final newReviews = current.reviews + 1;
    _therapists[index] = current.copyWith(
      rating: double.parse((totalScore / newReviews).toStringAsFixed(1)),
      reviews: newReviews,
    );
    SupabaseService.instance.syncTherapist(_therapists[index]);
    notifyListeners();
  }

  // --- Peer Groups ---
  void createPeerGroup(PeerGroup group) {
    _peerGroups.insert(0, group);
    SupabaseService.instance.syncPeerGroup(group);
    notifyListeners();
  }

  void joinPeerGroup(String groupId) {
    final index = _peerGroups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    _peerGroups[index] =
        _peerGroups[index].copyWith(members: _peerGroups[index].members + 1);
    SupabaseService.instance.syncPeerGroup(_peerGroups[index]);
    notifyListeners();
  }

  // --- Self-Guided Programs ---
  void createProgram(SelfGuidedProgram program) {
    _programs.insert(0, program);
    SupabaseService.instance.syncProgram(program);
    notifyListeners();
  }

  void advanceProgramModule(String programId) {
    final index = _programs.indexWhere((p) => p.id == programId);
    if (index == -1) return;
    final current = _programs[index];
    if (current.completedModules < current.totalModules) {
      final nextModuleCount = current.completedModules + 1;

      // Update module items status if available
      final updatedModules = List<ProgramModuleItem>.from(current.modules);
      if (current.completedModules < updatedModules.length) {
        updatedModules[current.completedModules] =
            updatedModules[current.completedModules].copyWith(isCompleted: true);
      }

      _programs[index] = current.copyWith(
        completedModules: nextModuleCount,
        modules: updatedModules,
      );
      if (_streakDays == 0) _streakDays = 1;
      SupabaseService.instance.syncProgram(_programs[index]);
      notifyListeners();
    }
  }

  void completeSpecificModule(String programId, int stepIndex) {
    final index = _programs.indexWhere((p) => p.id == programId);
    if (index == -1) return;
    final current = _programs[index];
    final updatedModules = List<ProgramModuleItem>.from(current.modules);
    final modIndex = updatedModules.indexWhere((m) => m.stepIndex == stepIndex);

    if (modIndex != -1) {
      updatedModules[modIndex] = updatedModules[modIndex].copyWith(isCompleted: true);
    }
    final completedCount = updatedModules.where((m) => m.isCompleted).length;

    _programs[index] = current.copyWith(
      completedModules: completedCount,
      modules: updatedModules,
    );
    if (_streakDays == 0) _streakDays = 1;
    SupabaseService.instance.syncProgram(_programs[index]);
    notifyListeners();
  }

  // --- Sessions & Messages ---
  List<ChatMessage> getMessages(String roomId) {
    return List.unmodifiable(_sessionThreads[roomId] ?? []);
  }

  void sendMessage(String roomId, ChatMessage message) {
    _sessionThreads.putIfAbsent(roomId, () => []);
    _sessionThreads[roomId]!.add(message);
    SupabaseService.instance.sendChatMessage(roomId, message);
    notifyListeners();
  }

  void toggleSaveMessageResource(String roomId, String messageId) {
    final list = _sessionThreads[roomId];
    if (list == null) return;
    final index = list.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    final wasSaved = list[index].isSavedResource;
    list[index] = list[index].copyWith(isSavedResource: !wasSaved);
    _savedResourcesCount += wasSaved ? -1 : 1;
    notifyListeners();
  }

  void recordCompletedSession() {
    _sessionsCompleted += 1;
    if (_streakDays == 0) _streakDays = 1;
    notifyListeners();
  }
}
