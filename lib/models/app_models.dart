import 'package:flutter/material.dart';

enum VerificationStatus { pending, approved, rejected }

class UserProfile {
  final String pseudonym;
  final String avatar;

  UserProfile({
    required this.pseudonym,
    required this.avatar,
  });
}

class AdminProfile {
  final String realName;
  final String email;
  final String adminRole;
  final DateTime loggedInAt;

  AdminProfile({
    required this.realName,
    required this.email,
    this.adminRole = 'Security & Compliance Admin',
    required this.loggedInAt,
  });

  String get pseudonym => 'Admin ($realName)';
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
  final String legalName;
  final String email;
  final String licenseNumber;
  final String passportPhotoRef; // URL, file path, or base64 photo
  final bool govtVerified;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;

  // Public Anonymous Profile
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
    required this.legalName,
    this.email = '',
    required this.licenseNumber,
    required this.passportPhotoRef,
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
  });

  Therapist copyWith({
    bool? govtVerified,
    VerificationStatus? verificationStatus,
    String? rejectionReason,
    double? rating,
    int? reviews,
  }) {
    return Therapist(
      id: id,
      legalName: legalName,
      email: email,
      licenseNumber: licenseNumber,
      passportPhotoRef: passportPhotoRef,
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
}

class ProgramModuleItem {
  final int stepIndex; // 1 to totalModules
  final String title;
  final String content;
  final String reflectionPrompt;
  final bool isCompleted;

  const ProgramModuleItem({
    required this.stepIndex,
    required this.title,
    required this.content,
    this.reflectionPrompt = '',
    this.isCompleted = false,
  });

  ProgramModuleItem copyWith({
    String? title,
    String? content,
    String? reflectionPrompt,
    bool? isCompleted,
  }) {
    return ProgramModuleItem(
      stepIndex: stepIndex,
      title: title ?? this.title,
      content: content ?? this.content,
      reflectionPrompt: reflectionPrompt ?? this.reflectionPrompt,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class SelfGuidedProgram {
  final String id;
  final String title;
  final String description;
  final String authorPseudonym;
  final String therapyCategory;
  final int totalModules; // Minimum 6
  final int completedModules;
  final List<ProgramModuleItem> modules;
  final DateTime createdAt;

  const SelfGuidedProgram({
    required this.id,
    required this.title,
    this.description = '',
    this.authorPseudonym = 'Licensed Specialist',
    this.therapyCategory = 'cbt',
    required this.totalModules,
    this.completedModules = 0,
    this.modules = const [],
    required this.createdAt,
  });

  double get progress =>
      totalModules == 0 ? 0.0 : (completedModules / totalModules).clamp(0.0, 1.0);

  bool get isDone => completedModules >= totalModules;

  SelfGuidedProgram copyWith({
    int? completedModules,
    List<ProgramModuleItem>? modules,
  }) {
    return SelfGuidedProgram(
      id: id,
      title: title,
      description: description,
      authorPseudonym: authorPseudonym,
      therapyCategory: therapyCategory,
      totalModules: totalModules,
      completedModules: completedModules ?? this.completedModules,
      modules: modules ?? this.modules,
      createdAt: createdAt,
    );
  }
}

class ChatMessage {
  final String id;
  final String senderName;
  final bool isUser;
  final String content;
  final DateTime timestamp;
  final bool isSavedResource;

  ChatMessage({
    required this.id,
    required this.senderName,
    required this.isUser,
    required this.content,
    required this.timestamp,
    this.isSavedResource = false,
  });

  ChatMessage copyWith({bool? isSavedResource}) {
    return ChatMessage(
      id: id,
      senderName: senderName,
      isUser: isUser,
      content: content,
      timestamp: timestamp,
      isSavedResource: isSavedResource ?? this.isSavedResource,
    );
  }
}
