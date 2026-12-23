import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_models.dart';

class SupabaseService extends ChangeNotifier {
  SupabaseClient get client => Supabase.instance.client;

  AdminProfile? currentAdmin;
  Therapist? currentTherapist;

  // Platform Access Controls
  bool allowNewUserSignups = true;
  bool allowTherapistApplications = true;
  bool allowPeerCircles = true;
  bool maintenanceMode = false;

  // Client Progress Stats
  int sessionsCompleted = 0;
  int streakDays = 0;
  final Set<String> savedMessageIds = {};
  final Map<String, int> programCompletedSteps = {};

  // ==========================================
  // PLATFORM SETTINGS
  // ==========================================
  Future<void> loadPlatformSettings() async {
    debugPrint('[Supabase] Loading platform settings...');
    try {
      final data = await client
          .from('platform_settings')
          .select()
          .eq('id', 1)
          .maybeSingle();

      if (data != null) {
        allowNewUserSignups = data['allow_new_user_signups'] ?? true;
        allowTherapistApplications =
            data['allow_therapist_applications'] ?? true;
        allowPeerCircles = data['allow_peer_circles'] ?? true;
        maintenanceMode = data['maintenance_mode'] ?? false;
        notifyListeners();
      }
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
          '[Supabase PostgrestException loadPlatformSettings] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error loadPlatformSettings] $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> updatePlatformSetting(String column, bool value) async {
    debugPrint('[Supabase] Updating platform setting $column -> $value');
    try {
      await client
          .from('platform_settings')
          .update({column: value}).eq('id', 1);
      await loadPlatformSettings();
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
          '[Supabase PostgrestException updatePlatformSetting] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error updatePlatformSetting] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ==========================================
  // ANONYMOUS CLIENT AUTH + ROLE MATCHING
  // ==========================================
  String _hashPassphrase(String passphrase) {
    return sha256.convert(utf8.encode(passphrase.trim())).toString();
  }

  Future<AdminProfile?> verifyAdminEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) {
      currentAdmin = null;
      notifyListeners();
      return null;
    }

    try {
      final result = await client.rpc(
        'match_admin_profile',
        params: {'check_email': normalized},
      );

      final rows = result is List
          ? result
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList()
          : [];

    if (rows.isEmpty) {
    currentAdmin = null;
    notifyListeners();
    return null;
    }

    final admin = AdminProfile.fromMap(rows.first);
    currentAdmin = admin;
    notifyListeners();
    return admin;
    } on PostgrestException catch (e) {
    debugPrint('[AdminMatch RPC PG Error] code=${e.code} msg=${e.message}');
    currentAdmin = null;
    notifyListeners();
    return null;
    } catch (e) {
    debugPrint('[AdminMatch RPC Error] $e');
    currentAdmin = null;
    notifyListeners();
    return null;
    }
  }

  Future<Therapist?> _checkAndLoadTherapistByPseudonym(String pseudonym) async {
    if (pseudonym.trim().isEmpty) return null;
    final cleanName = pseudonym.trim();

    try {
      final record = await client
          .from('therapists')
          .select()
          .ilike('pseudonym', cleanName)
          .maybeSingle();

      if (record != null) {
        final t = Therapist.fromMap(record);
        currentTherapist = t;
        notifyListeners();
        return t;
      }
    } catch (e) {
      debugPrint('[Supabase Therapist Pseudonym Check Error] $e');
    }
    return null;
  }

  Future<UserProfile> createAnonymousClient({
    required String pseudonym,
    required String passphrase,
    required String avatar,
    String email = '',
  }) async {
    final cleanPseudonym = pseudonym.trim();
    final cleanEmail = email.trim().toLowerCase();
    final hashed = _hashPassphrase(passphrase);

    final existing = await client
        .from('client_profiles')
        .select('id')
        .ilike('pseudonym', cleanPseudonym)
        .maybeSingle();
    if (existing != null) {
      throw Exception(
          'That pseudonym is already taken. Choose another or Sign In.');
    }

    final adminMatch =
    cleanEmail.isNotEmpty ? await verifyAdminEmail(cleanEmail) : null;
    final therapistMatch =
    await _checkAndLoadTherapistByPseudonym(cleanPseudonym);

    final inserted = await client
        .from('client_profiles')
        .insert({
      'pseudonym': cleanPseudonym,
      'passphrase_hash': hashed,
      'avatar': avatar,
      'email': cleanEmail.isEmpty ? null : cleanEmail,
      'is_admin': adminMatch != null,
    })
        .select()
        .single();

    return UserProfile(
      id: inserted['id'].toString(),
      pseudonym: inserted['pseudonym'] as String,
      avatar: (inserted['avatar'] as String?) ?? avatar,
      email: inserted['email'] as String?,
      isAdmin: adminMatch != null || (inserted['is_admin'] == true),
      isTherapist: therapistMatch != null,
      therapist: therapistMatch,
    );
  }

  Future<UserProfile> signInAnonymousClient({
    required String pseudonym,
    required String passphrase,
  }) async {
    final cleanPseudonym = pseudonym.trim();
    final hashed = _hashPassphrase(passphrase);

    final row = await client
        .from('client_profiles')
        .select()
        .ilike('pseudonym', cleanPseudonym)
        .maybeSingle();

    final storedHash = row?['passphrase_hash'] as String?;
    if (row == null || storedHash == null || storedHash != hashed) {
      throw Exception('Invalid pseudonym or secret passphrase.');
    }

    final savedEmail = (row['email'] as String?) ?? '';
    final adminMatch =
    savedEmail.isNotEmpty ? await verifyAdminEmail(savedEmail) : null;
    final therapistMatch =
    await _checkAndLoadTherapistByPseudonym(cleanPseudonym);

    return UserProfile(
      id: row['id'].toString(),
      pseudonym: row['pseudonym'] as String,
      avatar: (row['avatar'] as String?) ?? 'fox',
      email: savedEmail.isEmpty ? null : savedEmail,
      isAdmin: adminMatch != null || (row['is_admin'] == true),
      isTherapist: therapistMatch != null,
      therapist: therapistMatch,
    );
  }

  // ==========================================
  // CLIENT RECOVERY & PROFILE / SETTINGS
  // ==========================================
  Future<void> resetClientPassphrase({
    required String pseudonym,
    required String recoveryEmail,
    required String newPassphrase,
  }) async {
    final cleanPseudo = pseudonym.trim();
    final cleanEmail = recoveryEmail.trim().toLowerCase();

    final row = await client
        .from('client_profiles')
        .select('id, email')
        .ilike('pseudonym', cleanPseudo)
        .maybeSingle();

    final savedEmail = (row?['email'] as String? ?? '').trim().toLowerCase();
    if (row == null || savedEmail.isEmpty || savedEmail != cleanEmail) {
      throw Exception('No account found.');
    }

    await client
        .from('client_profiles')
        .update({'passphrase_hash': _hashPassphrase(newPassphrase)})
        .eq('id', row['id']);
  }

  Future<UserProfile> updateClientProfile({
    required String userId,
    required String pseudonym,
    required String avatar,
    String? email,
  }) async {
    final cleanPseudonym = pseudonym.trim();
    final cleanEmail = (email ?? '').trim().toLowerCase();
    final adminMatch =
    cleanEmail.isNotEmpty ? await verifyAdminEmail(cleanEmail) : null;
    final therapistMatch =
    await _checkAndLoadTherapistByPseudonym(cleanPseudonym);

    final updated = await client
        .from('client_profiles')
        .update({
      'pseudonym': cleanPseudonym,
      'avatar': avatar,
      'email': cleanEmail.isEmpty ? null : cleanEmail,
      'is_admin': adminMatch != null,
    })
        .eq('id', userId)
        .select()
        .single();

    return UserProfile(
      id: updated['id'].toString(),
      pseudonym: updated['pseudonym'] as String,
      avatar: (updated['avatar'] as String?) ?? avatar,
      email: updated['email'] as String?,
      isAdmin: adminMatch != null || (updated['is_admin'] == true),
      isTherapist: therapistMatch != null,
      therapist: therapistMatch,
    );
  }

  Future<void> deleteClientAccount(String userId) async {
    await client.from('client_profiles').delete().eq('id', userId);
    notifyListeners();
  }

  // ==========================================
  // ADMIN AUTH (Real Name + Email -> Pseudonym)
  // ==========================================
  String _generateAdminPseudonym(String realName) {
    const prefixes = ['Aegis', 'Sentinel', 'Cipher', 'Vanguard', 'Warden'];
    final rand = Random(realName.hashCode ^ DateTime.now().millisecond);
    final tag = prefixes[rand.nextInt(prefixes.length)];
    final num = 100 + rand.nextInt(899);
    return 'Admin_$tag$num';
  }

  Future<AdminProfile> signInOrRegisterAdmin({
    required String realName,
    required String email,
    required String password,
    required bool isRegister,
  }) async {
    debugPrint(
        '[Supabase Auth] Admin Auth (isRegister: $isRegister, email: $email)');
    try {
      AuthResponse authRes;
      if (isRegister) {
        authRes = await client.auth.signUp(email: email, password: password);
      } else {
        authRes = await client.auth
            .signInWithPassword(email: email, password: password);
      }

      final user = authRes.user;
      if (user == null) {
        throw Exception('Authentication failed. User session is null.');
      }

      final existing = await client
          .from('admin_profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (existing != null) {
        currentAdmin = AdminProfile.fromMap(existing);
      } else {
        final pseudonym = _generateAdminPseudonym(realName);
        final inserted = await client
            .from('admin_profiles')
            .insert({
          'id': user.id,
          'real_name': realName,
          'email': email,
          'pseudonym': pseudonym,
        })
            .select()
            .single();
        currentAdmin = AdminProfile.fromMap(inserted);
      }

      notifyListeners();
      return currentAdmin!;
    } on AuthException catch (e, stackTrace) {
      debugPrint('[Supabase AuthException Admin] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException Admin] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error Admin Auth] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ==========================================
  // THERAPIST AUTH & REGISTRATION
  // ==========================================
  Future<Therapist?> signInTherapist({
    required String email,
    required String password,
  }) async {
    debugPrint('[Supabase Auth] Signing in therapist with email $email');
    try {
      final res = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw Exception('Invalid login credentials.');
      }

      final record = await client
          .from('therapists')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (record != null) {
        currentTherapist = Therapist.fromMap(record);
        notifyListeners();
        return currentTherapist;
      }
      return null;
    } on AuthException catch (e, stackTrace) {
      debugPrint('[Supabase AuthException signInTherapist] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException signInTherapist] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error signInTherapist] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Therapist?> refreshCurrentTherapist() async {
    final user = client.auth.currentUser;
    final targetId = currentTherapist?.id;
    if (user == null && targetId == null) return currentTherapist;

    try {
      final query = client.from('therapists').select();
      final record = user != null
          ? await query.eq('user_id', user.id).maybeSingle()
          : await query.eq('id', targetId!).maybeSingle();

      if (record != null) {
        currentTherapist = Therapist.fromMap(record);
        notifyListeners();
      }
      return currentTherapist;
    } catch (e) {
      debugPrint('[Supabase refreshCurrentTherapist Error] $e');
      return currentTherapist;
    }
  }

  Future<String> uploadPassportPhoto(Uint8List bytes, String fileName) async {
    final user = client.auth.currentUser;
    if (user == null || client.auth.currentSession == null) {
      throw Exception('Authentication required to upload KYC documents.');
    }

    final extension = fileName.split('.').last.toLowerCase();
    const allowedExtensions = ['jpg', 'jpeg', 'png'];
    if (!allowedExtensions.contains(extension)) {
      throw Exception('Only JPG, JPEG and PNG images are supported.');
    }
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw Exception('Image must be between 1 byte and 5 MB.');
    }

    final contentType = extension == 'png' ? 'image/png' : 'image/jpeg';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomPart = Random.secure().nextInt(1 << 32);
    final path = '${user.id}/passports/${timestamp}_$randomPart.$extension';

    debugPrint('[Supabase Storage] Uploading therapist KYC document');
    await client.storage.from('kyc-passports').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    return path;
  }

  Future<String> getPassportSignedUrl(String path) async {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    try {
      return await client.storage
          .from('kyc-passports')
          .createSignedUrl(path, 3600);
    } catch (e) {
      debugPrint('[Supabase Storage Signed URL Error] $e');
      return path;
    }
  }

  Future<Therapist> registerTherapistApplication({
    required String email,
    required String password,
    required String legalName,
    required String licenseNumber,
    required Uint8List passportBytes,
    required String passportFileName,
    required String pseudonym,
    required String therapyCategory,
    required String specialty,
    required String experience,
    required String availability,
    required List<String> sessionTypes,
    required String bio,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    debugPrint('[Supabase] Registering therapist application');

    if (!allowTherapistApplications) {
      throw Exception('Therapist applications are currently disabled.');
    }
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw Exception('Email and password are required.');
    }

    try {
      // STEP 1: Check current authentication session
      User? user = client.auth.currentUser;
      Session? session = client.auth.currentSession;

      // STEP 2: Authenticate the applicant
      if (session == null || user == null) {
        debugPrint('[Supabase Auth] Establishing therapist session');
        try {
          final response = await client.auth.signUp(
            email: normalizedEmail,
            password: password,
            emailRedirectTo: 'com.amoney.anoncare://login-callback/',
          );
          user = response.user ?? client.auth.currentUser;
          session = response.session ?? client.auth.currentSession;

          if (session == null && user == null) {
            throw Exception(
              'A verification email was sent to $normalizedEmail. '
              'Please confirm your email link, then sign in to submit your therapist application.',
            );
          }
        } on AuthException catch (e) {
          if (e.message.toLowerCase().contains('already registered') ||
              e.message.toLowerCase().contains('user_already_exists')) {
            final signInRes = await client.auth.signInWithPassword(
              email: normalizedEmail,
              password: password,
            );
            user = signInRes.user ?? client.auth.currentUser;
            session = signInRes.session ?? client.auth.currentSession;
          } else {
            rethrow;
          }
        }
      }

      // STEP 3: Validate authenticated identity
      if (user == null || session == null) {
        throw Exception('Authentication is required before registration.');
      }
      if ((user.email ?? '').trim().toLowerCase() != normalizedEmail) {
        throw Exception(
          'Another account is currently signed in. '
              'Please sign out and use your therapist account.',
        );
      }

      final userId = user.id;
      debugPrint('[Supabase Auth] Valid therapist session established');

      // STEP 4: Check for an existing application
      final existing = await client
          .from('therapists')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      if (existing != null) {
        throw Exception(
          'A therapist application already exists for this account.',
        );
      }

      // STEP 5: Upload verification document and insert application
      String? uploadedPhotoPath;
      try {
        uploadedPhotoPath = await uploadPassportPhoto(
          passportBytes,
          passportFileName,
        );

        final Map<String, dynamic> insertData = {
          'user_id': userId,
          'legal_name': legalName.trim(),
          'license_number': licenseNumber.trim(),
          'passport_photo_url': uploadedPhotoPath,
          'govt_verified': false,
          'verification_status': 'pending',
          'pseudonym': pseudonym.trim(),
          'therapy_category': therapyCategory,
          'specialty': specialty,
          'experience': experience,
          'availability': availability,
          'session_types': sessionTypes,
          'bio': bio.trim(),
        };

        final inserted = await client
            .from('therapists')
            .insert(insertData)
            .select()
            .single();

        currentTherapist = Therapist.fromMap(inserted);
        notifyListeners();
        debugPrint('[Supabase] Therapist application submitted successfully');
        return currentTherapist!;
      } catch (e) {
        if (uploadedPhotoPath != null) {
          try {
            await client.storage
                .from('kyc-passports')
                .remove([uploadedPhotoPath]);
            debugPrint(
              '[Supabase Storage] Failed application upload cleaned up',
            );
          } catch (cleanupError) {
            debugPrint('[Supabase Storage Cleanup Error] $cleanupError');
          }
        }
        rethrow;
      }
    } on AuthException catch (e, stackTrace) {
      debugPrint('[Supabase Auth Error registerTherapist] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
        '[Supabase Database Error registerTherapist] '
            '${e.message} | Code: ${e.code}',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error registerTherapist] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ==========================================
  // ADMIN VERIFICATION ACTIONS
  // ==========================================
  Stream<List<Therapist>> streamAllTherapists() {
    debugPrint('[Supabase Stream] Streaming all therapists for admin review...');
    return client
        .from('therapists')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(Therapist.fromMap).toList());
  }

  Future<void> setGovtVerified(String therapistId, bool verified) async {
    debugPrint(
        '[Supabase] Updating govt_verified -> $verified for therapist $therapistId');
    try {
      await client
          .from('therapists')
          .update({'govt_verified': verified}).eq('id', therapistId);
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException setGovtVerified] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error setGovtVerified] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> approveTherapist(String therapistId) async {
    debugPrint('[Supabase] Approving therapist $therapistId');
    try {
      await client.from('therapists').update({
        'verification_status': 'approved',
        'rejection_reason': null,
      }).eq('id', therapistId);
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException approveTherapist] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error approveTherapist] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> rejectTherapist(String therapistId, String reason) async {
    debugPrint(
        '[Supabase] Rejecting therapist $therapistId with reason: $reason');
    try {
      await client.from('therapists').update({
        'verification_status': 'rejected',
        'rejection_reason': reason,
      }).eq('id', therapistId);
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException rejectTherapist] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error rejectTherapist] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> resetTherapistToPending(String therapistId) async {
    debugPrint('[Supabase] Resetting therapist $therapistId to pending');
    try {
      await client.from('therapists').update({
        'verification_status': 'pending',
      }).eq('id', therapistId);
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
          '[Supabase PostgrestException resetTherapistToPending] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error resetTherapistToPending] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ==========================================
  // SELF-GUIDED PROGRAMS (Therapist-Created, Min 6 Steps)
  // ==========================================
  Future<void> createSelfGuidedProgram({
    required Therapist therapist,
    required String title,
    required String category,
    required List<ProgramStepItem> steps,
  }) async {
    debugPrint(
        '[Supabase] Creating self-guided program "$title" (${steps.length} steps)');
    if (steps.length < 6) {
      throw Exception('A self-guided program must contain at least 6 steps.');
    }
    try {
      await client.from('self_guided_programs').insert({
        'therapist_id': therapist.id,
        'therapist_pseudonym': therapist.pseudonym,
        'title': title,
        'category': category,
        'steps': steps.map((s) => s.toMap()).toList(),
      });
      notifyListeners();
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
          '[Supabase PostgrestException createSelfGuidedProgram] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error createSelfGuidedProgram] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<SelfGuidedProgram>> fetchSelfGuidedPrograms() async {
    debugPrint('[Supabase] Fetching self-guided programs...');
    try {
      final rows = await client
          .from('self_guided_programs')
          .select()
          .order('created_at', ascending: false);
      return (rows as List)
          .map((r) => SelfGuidedProgram.fromMap(Map<String, dynamic>.from(r)))
          .toList();
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
          '[Supabase PostgrestException fetchSelfGuidedPrograms] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error fetchSelfGuidedPrograms] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  void markProgramStepCompleted(String programId, int totalSteps) {
    final current = programCompletedSteps[programId] ?? 0;
    if (current < totalSteps) {
      programCompletedSteps[programId] = current + 1;
      if (streakDays == 0) streakDays = 1;
      notifyListeners();
    }
  }

  // ==========================================
  // PEER GROUPS & THERAPIST MATCHING
  // ==========================================
  Future<List<Therapist>> fetchApprovedTherapists(String category) async {
    debugPrint(
        '[Supabase] Fetching approved therapists for category: $category');
    try {
      final rows = await client
          .from('therapists')
          .select()
          .eq('therapy_category', category)
          .eq('verification_status', 'approved')
          .order('created_at', ascending: false);
      return (rows as List)
          .map((r) => Therapist.fromMap(Map<String, dynamic>.from(r)))
          .toList();
    } on PostgrestException catch (e, stackTrace) {
      debugPrint(
          '[Supabase PostgrestException fetchApprovedTherapists] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error fetchApprovedTherapists] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<PeerGroup>> fetchPeerGroups() async {
    debugPrint('[Supabase] Fetching peer groups...');
    try {
      final rows = await client
          .from('peer_groups')
          .select()
          .order('created_at', ascending: false);
      return (rows as List)
          .map((r) => PeerGroup.fromMap(Map<String, dynamic>.from(r)))
          .toList();
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException fetchPeerGroups] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error fetchPeerGroups] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> createPeerGroup({
    required String name,
    required String createdBy,
    required String nextSession,
    required String description,
  }) async {
    debugPrint('[Supabase] Creating peer group: $name');
    try {
      await client.from('peer_groups').insert({
        'name': name,
        'created_by': createdBy,
        'members': 1,
        'next_session': nextSession,
        'description': description,
      });
      notifyListeners();
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException createPeerGroup] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error createPeerGroup] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> joinPeerGroup(PeerGroup group) async {
    debugPrint('[Supabase] Joining peer group: ${group.id}');
    try {
      await client
          .from('peer_groups')
          .update({'members': group.members + 1}).eq('id', group.id);
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException joinPeerGroup] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error joinPeerGroup] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> rateTherapist(Therapist therapist, double newRating) async {
    debugPrint('[Supabase] Rating therapist ${therapist.id} -> $newRating');
    try {
      final total = (therapist.rating * therapist.reviews) + newRating;
      final count = therapist.reviews + 1;
      final avg = double.parse((total / count).toStringAsFixed(1));

      await client.from('therapists').update({
        'rating': avg,
        'reviews': count,
      }).eq('id', therapist.id);
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException rateTherapist] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error rateTherapist] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ==========================================
  // LIVE REALTIME CHAT MESSAGES
  // ==========================================
  Stream<List<ChatMessage>> streamRoomMessages(String roomId) {
    debugPrint('[Supabase Stream] Streaming room messages for room: $roomId');
    return client
        .from('session_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromMap).toList());
  }

  Future<void> sendRoomMessage({
    required String roomId,
    required String senderName,
    required bool isUser,
    required String content,
  }) async {
    debugPrint(
        '[Supabase] Sending room message to room $roomId from $senderName');
    try {
      await client.from('session_messages').insert({
        'room_id': roomId,
        'sender_name': senderName,
        'is_user': isUser,
        'content': content,
      });
    } on PostgrestException catch (e, stackTrace) {
      debugPrint('[Supabase PostgrestException sendRoomMessage] ${e.message}');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('[Supabase Error sendRoomMessage] $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  void toggleSaveResource(String messageId) {
    if (savedMessageIds.contains(messageId)) {
      savedMessageIds.remove(messageId);
    } else {
      savedMessageIds.add(messageId);
    }
    notifyListeners();
  }

  void recordSessionCompleted() {
    sessionsCompleted += 1;
    if (streakDays == 0) streakDays = 1;
    notifyListeners();
  }
}