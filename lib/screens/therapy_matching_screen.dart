import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

typedef StartSessionCallBack = void function ({
  Therapist? therapist,
  PeerGroup? peerGroup,
  String sessionFormat,
});

class TherapyMatchingScreen extends StatefulWidget {
  final UserProfile userProfile;
  final String therapyType;
  final AppStateRepository repository;
  final VoidCallback onBack;
  final StartSessionCallBack onStartSession;

  const TherapyMatchingScreen({
    super.key,
    required this.userProfile,
    required this.therapyType,
    required this.repository,
    required this.onBack,
    required this.onStartSession,
  });

  @override
  State<TherapyMatchingScreen> createState() => _TherapyMatchingScreenState();
}
  }
}
