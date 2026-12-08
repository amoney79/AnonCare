import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_models.dart';

/// Supabase Database & Realtime Integration Service for AnonCare
///
/// Required Database SQL Schema for Supabase SQL Editor:
/// ```sql
/// CREATE TABLE IF NOT EXISTS therapists (
///   id TEXT PRIMARY KEY,
///   legal_name TEXT NOT NULL,
///   email TEXT,
///   license_number TEXT NOT NULL,
///   passport_photo_ref TEXT,
///   govt_verified BOOLEAN DEFAULT FALSE,
///   verification_status TEXT DEFAULT 'pending',
///   rejection_reason TEXT,
///   pseudonym TEXT NOT NULL,
///   therapy_category TEXT NOT NULL,
///   specialty TEXT,
///   experience TEXT,
///   rating FLOAT DEFAULT 0.0,
///   reviews INT DEFAULT 0,
///   availability TEXT,
///   session_types JSONB,
///   bio TEXT,
///   created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
/// );
///
/// CREATE TABLE IF NOT EXISTS peer_groups (
///   id TEXT PRIMARY KEY,
///   name TEXT NOT NULL,
///   created_by TEXT NOT NULL,
///   members INT DEFAULT 1,
///   next_session TEXT,
///   description TEXT
/// );
///
/// CREATE TABLE IF NOT EXISTS self_guided_programs (
///   id TEXT PRIMARY KEY,
///   title TEXT NOT NULL,
///   description TEXT,
///   author_pseudonym TEXT,
///   therapy_category TEXT,
///   total_modules INT NOT NULL DEFAULT 6,
///   modules_data JSONB,
///   created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
/// );
///
/// CREATE TABLE IF NOT EXISTS chat_messages (
///   id TEXT PRIMARY KEY,
///   room_id TEXT NOT NULL,
///   sender_name TEXT NOT NULL,
///   is_user BOOLEAN DEFAULT TRUE,
///   content TEXT NOT NULL,
///   is_saved_resource BOOLEAN DEFAULT FALSE,
///   created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
/// );
/// ```
class SupabaseService {
  static final SupabaseService instance = SupabaseService._internal();

  SupabaseService._internal();

  bool _isInitialized = false;
  String? _currentUrl;

  bool get isInitialized => _isInitialized;
  String? get currentUrl => _currentUrl;

  /// Initialize Supabase client dynamically with URL and Anon Key
  Future<bool> initialize({required String url, required String anonKey}) async {
    try {
      if (url.trim().isEmpty || anonKey.trim().isEmpty) {
        return false;
      }
      await Supabase.initialize(
        url: url.trim(),
        publishableKey: anonKey.trim(),
        debug: kDebugMode,
      );
      _isInitialized = true;
      _currentUrl = url.trim();
      debugPrint('[Supabase] Initialized successfully with $url');
      return true;
    } catch (e) {
      debugPrint('[Supabase] Initialization error: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Check connection health
  Future<bool> testConnection() async {
    if (!_isInitialized) return false;
    try {
      final res = await Supabase.instance.client
          .from('therapists')
          .select('id')
          .limit(1);
      return res.isNotEmpty;
    } catch (e) {
      debugPrint('[Supabase] Health check error: $e');
      return false;
    }
  }

  // --- Therapists Sync ---
  Future<void> syncTherapist(Therapist t) async {
    if (!_isInitialized) return;
    try {
      await Supabase.instance.client.from('therapists').upsert({
        'id': t.id,
        'legal_name': t.legalName,
        'email': t.email,
        'license_number': t.licenseNumber,
        'passport_photo_ref': t.passportPhotoRef,
        'govt_verified': t.govtVerified,
        'verification_status': t.verificationStatus.name,
        'rejection_reason': t.rejectionReason,
        'pseudonym': t.pseudonym,
        'therapy_category': t.therapyCategory,
        'specialty': t.specialty,
        'experience': t.experience,
        'rating': t.rating,
        'reviews': t.reviews,
        'availability': t.availability,
        'session_types': t.sessionTypes,
        'bio': t.bio,
      });
    } catch (e) {
      debugPrint('[Supabase] syncTherapist error: $e');
    }
  }

  // --- Peer Groups Sync ---
  Future<void> syncPeerGroup(PeerGroup group) async {
    if (!_isInitialized) return;
    try {
      await Supabase.instance.client.from('peer_groups').upsert({
        'id': group.id,
        'name': group.name,
        'created_by': group.createdBy,
        'members': group.members,
        'next_session': group.nextSession,
        'description': group.description,
      });
    } catch (e) {
      debugPrint('[Supabase] syncPeerGroup error: $e');
    }
  }

  // --- Programs Sync ---
  Future<void> syncProgram(SelfGuidedProgram program) async {
    if (!_isInitialized) return;
    try {
      final modulesJson = program.modules
          .map((m) => {
        'step_index': m.stepIndex,
        'title': m.title,
        'content': m.content,
        'reflection_prompt': m.reflectionPrompt,
        'is_completed': m.isCompleted,
      })
          .toList();

      await Supabase.instance.client.from('self_guided_programs').upsert({
        'id': program.id,
        'title': program.title,
        'description': program.description,
        'author_pseudonym': program.authorPseudonym,
        'therapy_category': program.therapyCategory,
        'total_modules': program.totalModules,
        'modules_data': modulesJson,
      });
    } catch (e) {
      debugPrint('[Supabase] syncProgram error: $e');
    }
  }

  // --- Live Chat Sync ---
  Future<void> sendChatMessage(String roomId, ChatMessage message) async {
    if (!_isInitialized) return;
    try {
      await Supabase.instance.client.from('chat_messages').insert({
        'id': message.id,
        'room_id': roomId,
        'sender_name': message.senderName,
        'is_user': message.isUser,
        'content': message.content,
        'is_saved_resource': message.isSavedResource,
        'created_at': message.timestamp.toIso8601String(),
      });
    } catch (e) {
      debugPrint('[Supabase] sendChatMessage error: $e');
    }
  }
}
