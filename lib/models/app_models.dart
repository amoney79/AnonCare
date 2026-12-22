import 'package:flutter/material.dart';

enum VerificationStatus { pending, approved, rejected }

class UserProfile {
  final String id;
  final String pseudonym;
  final String avatar;
  final String? email;
  final bool isAdmin;
  final bool isTherapist;
  final Therapist? therapist;

  UserProfile({
    this.id = '',
    required this.pseudonym,
    required this.avatar,
    this.email,
    this.isAdmin = false,
    this.isTherapist = false,
    this.therapist,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id']?.toString() ?? '',
      pseudonym: map['pseudonym'] ?? 'Anonymous',
      avatar: map['avatar'] ?? 'fox',
      email: map['email'],
      isAdmin: map['is_admin'] ?? false,
      isTherapist: map['is_therapist'] ?? false,
    );
  }
}

class AdminProfile {
  final String id;
  final String realName;
  final String email;
  final String pseudonym;
  final DateTime? loggedInAt;

  AdminProfile({
    this.id = 'admin_1',
    required this.realName,
    required this.email,
    String? pseudonym,
    this.loggedInAt,
  }) : pseudonym = pseudonym ?? 'Admin ($realName)';

  factory AdminProfile.fromMap(Map<String, dynamic> map) {
    return AdminProfile(
      id: map['id']?.toString() ?? 'admin_1',
      realName: map['real_name'] ?? 'Admin User',
      email: map['email'] ?? '',
      pseudonym: map['pseudonym'],
    );
  }
}

class AvatarOption {
  final String id;
  final String emoji;
  final Color bgColor;

  const AvatarOption({
    required this.id,
    required this.emoji,
    required this.bgColor,
  });
}

const List<AvatarOption> kAvatarOptions = [
  AvatarOption(id: 'fox', emoji: '🦊', bgColor: Color(0xFFFFEDD5)),
  AvatarOption(id: 'cat', emoji: '🐱', bgColor: Color(0xFFF3E8FF)),
  AvatarOption(id: 'dog', emoji: '🐶', bgColor: Color(0xFFDBEAFE)),
  AvatarOption(id: 'bear', emoji: '🐻', bgColor: Color(0xFFFEF3C7)),
  AvatarOption(id: 'panda', emoji: '🐼', bgColor: Color(0xFFF1F5F9)),
  AvatarOption(id: 'koala', emoji: '🐨', bgColor: Color(0xFFF3F4F6)),
  AvatarOption(id: 'rabbit', emoji: '🐰', bgColor: Color(0xFFFCE7F3)),
  AvatarOption(id: 'penguin', emoji: '🐧', bgColor: Color(0xFFE0E7FF)),
];

String getAvatarEmoji(String id) {
  return kAvatarOptions
      .firstWhere(
        (a) => a.id == id,
    orElse: () => const AvatarOption(
      id: 'default',
      emoji: '👤',
      bgColor: Color(0xFFE0E7FF),
    ),
  )
      .emoji;
}

class TherapyOption {
  final String id;
  final String name;
  final String fullName;
  final String description;
  final IconData icon;
  final Color color;
  final Color lightColor;
  final Color borderColor;

  const TherapyOption({
    required this.id,
    required this.name,
    required this.fullName,
    required this.description,
    required this.icon,
    required this.color,
    required this.lightColor,
    required this.borderColor,
  });
}

const List<TherapyOption> kTherapyOptions = [
  TherapyOption(
    id: 'cbt',
    name: 'CBT',
    fullName: 'Cognitive Behavioral Therapy',
    description: 'Structured skill-building for thoughts and behaviors',
    icon: Icons.psychology_outlined,
    color: Color(0xFF3B82F6),
    lightColor: Color(0xFFEFF6FF),
    borderColor: Color(0xFFBFDBFE),
  ),
  TherapyOption(
    id: 'dbt',
    name: 'DBT',
    fullName: 'Dialectical Behavior Therapy',
    description: 'Emotional regulation and distress tolerance',
    icon: Icons.favorite_border,
    color: Color(0xFFEC4899),
    lightColor: Color(0xFFFDF2F8),
    borderColor: Color(0xFFFBCFE8),
  ),
  TherapyOption(
    id: 'mindfulness',
    name: 'Mindfulness',
    fullName: 'Mindfulness Practice',
    description: 'Guided practices to reduce stress and improve focus',
    icon: Icons.spa_outlined,
    color: Color(0xFFA855F7),
    lightColor: Color(0xFFFAF5FF),
    borderColor: Color(0xFFE9D5FF),
  ),
  TherapyOption(
    id: 'peer',
    name: 'Peer Support',
    fullName: 'Peer Support Groups',
    description: 'Anonymous group support with shared experiences',
    icon: Icons.groups_outlined,
    color: Color(0xFF22C55E),
    lightColor: Color(0xFFF0FDF4),
    borderColor: Color(0xFFBBF7D0),
  ),
];

class Therapist {
  final String id;
  final String? userId;
  final String legalName;
  final String licenseNumber;
  final String passportPhotoUrl;
  final bool govtVerified;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;

  final String pseudonym;
  final String therapyCategory;
  final String specialty;
  final String experience;
  final double rating;
  final int reviews;
  final String availability;
  final List<String> sessionTypes;
  final String bio;

  const Therapist({
    required this.id,
    this.userId,
    required this.legalName,
    required this.licenseNumber,
    String? passportPhotoUrl,
    String? passportPhotoRef,
    this.govtVerified = false,
    this.verificationStatus = VerificationStatus.pending,
    this.rejectionReason,
    required this.pseudonym,
    required this.therapyCategory,
    required this.specialty,
    required this.experience,
    this.rating = 0.0,
    this.reviews = 0,
    required this.availability,
    required this.sessionTypes,
    required this.bio,
  })  : passportPhotoUrl = passportPhotoUrl ?? passportPhotoRef ?? '';

  String get passportPhotoRef => passportPhotoUrl;
  String get email => userId ?? '';

  Therapist copyWith({
    bool? govtVerified,
    VerificationStatus? verificationStatus,
    String? rejectionReason,
    double? rating,
    int? reviews,
  }) {
    return Therapist(
      id: id,
      userId: userId,
      legalName: legalName,
      licenseNumber: licenseNumber,
      passportPhotoUrl: passportPhotoUrl,
      govtVerified: govtVerified ?? this.govtVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      pseudonym: pseudonym,
      therapyCategory: therapyCategory,
      specialty: specialty,
      experience: experience,
      rating: rating ?? this.rating,
      reviews: reviews ?? this.reviews,
      availability: availability,
      sessionTypes: sessionTypes,
      bio: bio,
    );
  }

  factory Therapist.fromMap(Map<String, dynamic> map) {
    final statusStr = map['verification_status'] as String? ?? 'pending';
    final status = switch (statusStr) {
      'approved' => VerificationStatus.approved,
      'rejected' => VerificationStatus.rejected,
      _ => VerificationStatus.pending,
    };

    return Therapist(
      id: map['id'].toString(),
      userId: map['user_id']?.toString(),
      legalName: map['legal_name'] ?? '',
      licenseNumber: map['license_number'] ?? '',
      passportPhotoUrl: map['passport_photo_url'] ?? map['passport_photo_ref'] ?? '',
      govtVerified: map['govt_verified'] ?? false,
      verificationStatus: status,
      rejectionReason: map['rejection_reason'],
      pseudonym: map['pseudonym'] ?? '',
      therapyCategory: map['therapy_category'] ?? 'cbt',
      specialty: map['specialty'] ?? '',
      experience: map['experience'] ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      reviews: (map['reviews'] as num?)?.toInt() ?? 0,
      availability: map['availability'] ?? 'Available today',
      sessionTypes: List<String>.from(map['session_types'] ?? ['chat']),
      bio: map['bio'] ?? '',
    );
  }
}

typedef ProgramModuleItem = ProgramStepItem;

class ProgramStepItem {
  final int stepNumber;
  final String title;
  final String content;
  final String reflectionPrompt;
  final bool isCompleted;

  const ProgramStepItem({
    int? stepNumber,
    int? stepIndex,
    required this.title,
    required this.content,
    this.reflectionPrompt = '',
    this.isCompleted = false,
  }) : stepNumber = stepNumber ?? stepIndex ?? 1;

  int get stepIndex => stepNumber;

  ProgramStepItem copyWith({
    String? title,
    String? content,
    String? reflectionPrompt,
    bool? isCompleted,
  }) {
    return ProgramStepItem(
      stepNumber: stepNumber,
      title: title ?? this.title,
      content: content ?? this.content,
      reflectionPrompt: reflectionPrompt ?? this.reflectionPrompt,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toMap() => {
    'stepNumber': stepNumber,
    'title': title,
    'content': content,
    'reflectionPrompt': reflectionPrompt,
    'isCompleted': isCompleted,
  };

  factory ProgramStepItem.fromMap(Map<String, dynamic> map) {
    return ProgramStepItem(
      stepNumber: (map['stepNumber'] ?? map['step_index'] as num?)?.toInt() ?? 1,
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      reflectionPrompt: map['reflectionPrompt'] ?? map['reflection_prompt'] ?? '',
      isCompleted: map['isCompleted'] ?? map['is_completed'] ?? false,
    );
  }
}

class SelfGuidedProgram {
  final String id;
  final String therapistId;
  final String therapistPseudonym;
  final String title;
  final String category;
  final List<ProgramStepItem> steps;

  const SelfGuidedProgram({
    required this.id,
    String? therapistId,
    String? therapistPseudonym,
    String? authorPseudonym,
    required this.title,
    String? category,
    String? therapyCategory,
    String? description,
    int? totalModules,
    int? completedModules,
    List<ProgramStepItem>? steps,
    List<ProgramStepItem>? modules,
    DateTime? createdAt,
  })  : therapistId = therapistId ?? 'therapist_1',
        therapistPseudonym = therapistPseudonym ?? authorPseudonym ?? 'Licensed Specialist',
        category = category ?? therapyCategory ?? 'cbt',
        steps = steps ?? modules ?? const [];

  String get description => title;
  String get authorPseudonym => therapistPseudonym;
  String get therapyCategory => category;
  int get totalModules => steps.length;
  int get completedModules => steps.where((s) => s.isCompleted).length;
  double get progress => steps.isEmpty ? 0.0 : (completedModules / steps.length).clamp(0.0, 1.0);
  bool get isDone => steps.isNotEmpty && completedModules >= steps.length;
  List<ProgramStepItem> get modules => steps;

  SelfGuidedProgram copyWith({
    int? completedModules,
    List<ProgramStepItem>? steps,
    List<ProgramStepItem>? modules,
  }) {
    return SelfGuidedProgram(
      id: id,
      therapistId: therapistId,
      therapistPseudonym: therapistPseudonym,
      title: title,
      category: category,
      steps: steps ?? modules ?? this.steps,
    );
  }

  factory SelfGuidedProgram.fromMap(Map<String, dynamic> map) {
    final rawSteps = (map['steps'] ?? map['modules_data'] as List<dynamic>? ?? []);
    return SelfGuidedProgram(
      id: map['id'].toString(),
      therapistId: map['therapist_id']?.toString() ?? '',
      therapistPseudonym: map['therapist_pseudonym'] ?? map['author_pseudonym'] ?? 'Therapist',
      title: map['title'] ?? '',
      category: map['category'] ?? map['therapy_category'] ?? 'cbt',
      steps: rawSteps
          .map((s) => ProgramStepItem.fromMap(Map<String, dynamic>.from(s)))
          .toList(),
    );
  }
}

class PeerGroup {
  final String id;
  final String name;
  final String createdBy;
  final int members;
  final String nextSession;
  final String description;

  const PeerGroup({
    required this.id,
    required this.name,
    required this.createdBy,
    this.members = 1,
    required this.nextSession,
    required this.description,
  });

  PeerGroup copyWith({int? members}) {
    return PeerGroup(
      id: id,
      name: name,
      createdBy: createdBy,
      members: members ?? this.members,
      nextSession: nextSession,
      description: description,
    );
  }

  factory PeerGroup.fromMap(Map<String, dynamic> map) {
    return PeerGroup(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      createdBy: map['created_by'] ?? 'Member',
      members: (map['members'] as num?)?.toInt() ?? 1,
      nextSession: map['next_session'] ?? 'Open Now',
      description: map['description'] ?? '',
    );
  }
}

class ChatMessage {
  final String id;
  final String roomId;
  final String senderName;
  final bool isUser;
  final String content;
  final DateTime timestamp;
  final bool isSavedResource;

  ChatMessage({
    required this.id,
    this.roomId = '',
    required this.senderName,
    required this.isUser,
    required this.content,
    required this.timestamp,
    this.isSavedResource = false,
  });

  ChatMessage copyWith({bool? isSavedResource}) {
    return ChatMessage(
      id: id,
      roomId: roomId,
      senderName: senderName,
      isUser: isUser,
      content: content,
      timestamp: timestamp,
      isSavedResource: isSavedResource ?? this.isSavedResource,
    );
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'].toString(),
      roomId: map['room_id'] ?? '',
      senderName: map['sender_name'] ?? '',
      isUser: map['is_user'] ?? true,
      content: map['content'] ?? '',
      timestamp: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}
