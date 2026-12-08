import 'package:flutter/foundation.dart';
import '../models/app_models.dart';

class AppStateRepository extends ChangeNotifier {
  final List<Therapist> _therapists = [];
  final List<PeerGroup> _peerGroups = [];
  final List<SelfGuidedProgram> _programs = [];
  final Map<String, List<ChatMessage>> _sessionThreads = {};

  // App Access Governance Flags
  bool _allowNewUserSignups = true;
  bool _allowTherapistApplications = true;
  bool _allowPeerCircles = true;
  bool _maintenanceMode = false;

  int _sessionsCompleted = 0;
  int _streakDays = 0;
  int _savedResourcesCount = 0;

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

  // Getters
  List<Therapist> get allTherapists => List.unmodifiable(_therapists);
  List<PeerGroup> get allPeerGroups => List.unmodifiable(_peerGroups);
  List<SelfGuidedProgram> get allPrograms => List.unmodifiable(_programs);

  int get sessionsCompleted => _sessionsCompleted;
  int get streakDays => _streakDays;
  int get savedResourcesCount => _savedResourcesCount;

  // --- Therapists (Only APPROVED therapists are exposed to clients) ---
  List<Therapist> getApprovedTherapistsByCategory(String therapyCategory) {
    return _therapists
        .where((t) =>
    t.therapyCategory == therapyCategory &&
        t.verificationStatus == VerificationStatus.approved)
        .toList();
  }

  void registerTherapist(Therapist therapist) {
    _therapists.insert(0, therapist);
    notifyListeners();
  }

  void toggleGovtVerification(String therapistId, bool verified) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(govtVerified: verified);
    notifyListeners();
  }

  void approveTherapist(String therapistId) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(
      verificationStatus: VerificationStatus.approved,
      rejectionReason: null,
    );
    notifyListeners();
  }

  void rejectTherapist(String therapistId, String reason) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(
      verificationStatus: VerificationStatus.rejected,
      rejectionReason: reason,
    );
    notifyListeners();
  }

  void resetTherapistToPending(String therapistId) {
    final index = _therapists.indexWhere((t) => t.id == therapistId);
    if (index == -1) return;
    _therapists[index] = _therapists[index].copyWith(
      verificationStatus: VerificationStatus.pending,
    );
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
    notifyListeners();
  }

  // --- Peer Groups ---
  void createPeerGroup(PeerGroup group) {
    _peerGroups.insert(0, group);
    notifyListeners();
  }

  void joinPeerGroup(String groupId) {
    final index = _peerGroups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    _peerGroups[index] =
        _peerGroups[index].copyWith(members: _peerGroups[index].members + 1);
    notifyListeners();
  }

  // --- Self-Guided Programs ---
  void createProgram(SelfGuidedProgram program) {
    _programs.insert(0, program);
    notifyListeners();
  }

  void advanceProgramModule(String programId) {
    final index = _programs.indexWhere((p) => p.id == programId);
    if (index == -1) return;
    final current = _programs[index];
    if (current.completedModules < current.totalModules) {
      _programs[index] = current.copyWith(
        completedModules: current.completedModules + 1,
      );
      if (_streakDays == 0) _streakDays = 1;
      notifyListeners();
    }
  }

  // --- Sessions & Messages ---
  List<ChatMessage> getMessages(String roomId) {
    return List.unmodifiable(_sessionThreads[roomId] ?? []);
  }

  void sendMessage(String roomId, ChatMessage message) {
    _sessionThreads.putIfAbsent(roomId, () => []);
    _sessionThreads[roomId]!.add(message);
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