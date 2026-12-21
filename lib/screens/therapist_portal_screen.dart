import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class TherapistPortalScreen extends StatefulWidget {
  final Therapist therapist;
  final SupabaseService service;

  const TherapistPortalScreen({
    super.key,
    required this.therapist,
    required this.service,
  });

  @override
  State<TherapistPortalScreen> createState() => _TherapistPortalScreenState();
}

class _TherapistPortalScreenState extends State<TherapistPortalScreen> {
  final _programFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  int _stepCount = 6; // Enforced minimum of 6 steps
  late List<TextEditingController> _stepTitleControllers;
  late List<TextEditingController> _stepContentControllers;
  bool _isSavingProgram = false;
  bool _isRefreshingStatus = false;

  late Therapist _therapist;

  @override
  void initState() {
    super.initState();
    _therapist = widget.therapist;
    _initStepControllers(_stepCount);
  }

  void _initStepControllers(int count) {
    _stepTitleControllers =
        List.generate(count, (_) => TextEditingController());
    _stepContentControllers =
        List.generate(count, (_) => TextEditingController());
  }

  void _updateStepCount(int newCount) {
    if (newCount < 6) return;
    setState(() {
      if (newCount > _stepCount) {
        for (int i = _stepCount; i < newCount; i++) {
          _stepTitleControllers.add(TextEditingController());
          _stepContentControllers.add(TextEditingController());
        }
      } else {
        for (int i = _stepCount - 1; i >= newCount; i--) {
          _stepTitleControllers[i].dispose();
          _stepContentControllers[i].dispose();
          _stepTitleControllers.removeAt(i);
          _stepContentControllers.removeAt(i);
        }
      }
      _stepCount = newCount;
    });
  }

  Future<void> _refreshStatus() async {
    setState(() => _isRefreshingStatus = true);
    try {
      final updated = await widget.service.refreshCurrentTherapist();
      if (updated != null && mounted) {
        setState(() => _therapist = updated);
      }
    } finally {
      if (mounted) setState(() => _isRefreshingStatus = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (final c in _stepTitleControllers) {
      c.dispose();
    }
    for (final c in _stepContentControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _publishProgram() async {
    if (!_programFormKey.currentState!.validate()) return;

    setState(() => _isSavingProgram = true);
    try {
      final steps = List.generate(_stepCount, (i) {
        return ProgramStepItem(
          stepNumber: i + 1,
          title: _stepTitleControllers[i].text.trim(),
          content: _stepContentControllers[i].text.trim(),
        );
      });

      await widget.service.createSelfGuidedProgram(
        therapist: _therapist,
        title: _titleController.text.trim(),
        category: _therapist.therapyCategory,
        steps: steps,
      );

      if (!mounted) return;
      _titleController.clear();
      for (final c in _stepTitleControllers) {
        c.clear();
      }
      for (final c in _stepContentControllers) {
        c.clear();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Published $_stepCount-step Self-Guided Program to clients!'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error publishing program: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSavingProgram = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _therapist.legalName.isNotEmpty
        ? _therapist.legalName
        : _therapist.pseudonym;
    final isApproved =
        _therapist.verificationStatus == VerificationStatus.approved;
    final isRejected =
        _therapist.verificationStatus == VerificationStatus.rejected;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          isApproved
              ? 'Therapist Console • $displayName'
              : 'Application Status • $displayName',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            onPressed: _isRefreshingStatus ? null : _refreshStatus,
            icon: const Icon(Icons.refresh),
            tooltip: 'Check Verification Status',
          ),
          if (isApproved)
            TextButton.icon(
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/session',
                  arguments: {
                    'profile': UserProfile(
                      id: _therapist.id,
                      pseudonym: displayName,
                      avatar: 'owl',
                    ),
                    'therapyType': _therapist.therapyCategory,
                    'therapist': _therapist,
                    'sessionFormat': 'video',
                  },
                );
              },
              icon: const Icon(Icons.video_call_outlined),
              label: const Text('Live Room'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // =========================================================
                // 1. LOCKED VIEW WHILE PENDING OR REJECTED
                // =========================================================
                if (!isApproved) ...[
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isRejected
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isRejected
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isRejected
                              ? Icons.cancel_outlined
                              : Icons.hourglass_top_rounded,
                          size: 48,
                          color: isRejected
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFD97706),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          isRejected
                              ? 'Application Rejected'
                              : 'Verification Pending',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: isRejected
                                ? const Color(0xFF991B1B)
                                : const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isRejected
                              ? (_therapist.rejectionReason ??
                              'Your license credentials could not be verified.')
                              : 'Your profile ($displayName • License #${_therapist.licenseNumber}) is awaiting manual government verification and Admin approval.\n\nThe Self-Guided Program builder and client matching will unlock automatically once approved.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed:
                          _isRefreshingStatus ? null : _refreshStatus,
                          icon: _isRefreshingStatus
                              ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                              : const Icon(Icons.refresh, size: 18),
                          label: Text(_isRefreshingStatus
                              ? 'Checking...'
                              : 'Refresh Verification Status'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]

                // =========================================================
                // 2. UNLOCKED THERAPIST CONSOLE (ONLY ONCE APPROVED)
                // =========================================================
                else ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_outlined,
                            color: Color(0xFF16A34A)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Verified & Approved: $displayName (License #${_therapist.licenseNumber}) is live to clients.',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF14532D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Self-Guided Program Builder (Minimum 6 Steps)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Form(
                      key: _programFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Create Self-Guided Program (Minimum 6 Steps)',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'All selected steps require a title and full therapeutic content before publishing.',
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(height: 20),

                          TextFormField(
                            controller: _titleController,
                            decoration: InputDecoration(
                              labelText: 'Program Title',
                              hintText:
                              'e.g., 6-Step Cognitive Restructuring Workbook',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Program title is required'
                                : null,
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Number of Steps (Min 6):',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155),
                                ),
                              ),
                              DropdownButton<int>(
                                value: _stepCount,
                                items: [6, 7, 8, 10, 12]
                                    .map(
                                      (n) => DropdownMenuItem(
                                    value: n,
                                    child: Text('$n Steps'),
                                  ),
                                )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) _updateStepCount(val);
                                },
                              ),
                            ],
                          ),
                          const Divider(height: 28),

                          ...List.generate(_stepCount, (index) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 18),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Step ${index + 1} of $_stepCount',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF4F46E5),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _stepTitleControllers[index],
                                    decoration: InputDecoration(
                                      labelText: 'Step ${index + 1} Title',
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Step ${index + 1} title is required'
                                        : null,
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _stepContentControllers[index],
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      labelText:
                                      'Step ${index + 1} Therapeutic Exercise / Content',
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Step ${index + 1} content must be added'
                                        : null,
                                  ),
                                ],
                              ),
                            );
                          }),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                              _isSavingProgram ? null : _publishProgram,
                              icon: const Icon(Icons.publish_outlined),
                              label: Text(
                                _isSavingProgram
                                    ? 'Publishing...'
                                    : 'Publish All $_stepCount Steps to Clients',
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F46E5),
                                foregroundColor: Colors.white,
                                padding:
                                const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}