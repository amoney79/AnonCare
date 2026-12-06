import 'package:flutter/material.dart';

class UserProfile {
  final String pseudonym;
  final String avatar;
  final List<String> therapyTypes;

  UserProfile ({
    required this.pseudonym,
    required this.avatar,
    this.therapyTypes = const [],
});
}

class AvatarOption {
  final String id;
  final String emoji;
  final Color bgColor;

  const AvatarOption ({
    required this.id,
    required this.emoji,
    required this.bgColor
});
}
