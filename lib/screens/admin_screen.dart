import 'dart:io';
import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';
import '../services/supabase_service.dart';

class AdminScreen extends StatefulWidget {
  final AppStateRepository repository;

  const AdminScreen({
    super.key,
    required this.repository,
  });

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _statusFilter = 'all';

  final _supabaseUrlController = TextEditingController();
  final _supabaseKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _supabaseUrlController.dispose();
    _supabaseKeyController.dispose();
    super.dispose();
  }

  void _showSupabaseConfigDialog() {
    _supabaseUrlController.text = SupabaseService.instance.currentUrl ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_sync_outlined, color: Color(0xFF4F46E5)),
            SizedBox(width: 8),
            Text('Connect Supabase Database'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your Supabase Project URL and Anon API key to sync therapists, programs, and live chats to your cloud backend.',
                style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _supabaseUrlController,
                decoration: const InputDecoration(
                  labelText: 'Supabase Project URL',
                  hintText: 'https://xxxx.supabase.co',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _supabaseKeyController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Supabase Anon Key',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = await SupabaseService.instance.initialize(
                url: _supabaseUrlController.text,
                anonKey: _supabaseKeyController.text,
              );
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Supabase backend connected successfully!'
                        : 'Failed to connect to Supabase. Check credentials.'),
                    backgroundColor:
                    ok ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                  ),
                );
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
            ),
            child: const Text('Connect & Sync'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(Therapist therapist) {
    final reasonController = TextEditingController(
      text: 'License number could not be matched in government registry.',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject ${therapist.legalName}'),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.repository.rejectTherapist(
                therapist.id,
                reasonController.text.trim().isEmpty
                    ? 'Rejected during manual review.'
                    : reasonController.text.trim(),
              );
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
  }

  void _showPassportPreview(Therapist therapist) {
    final photoRef = therapist.passportPhotoRef.trim();
    final isUrl = photoRef.startsWith('http');
    final isFile = photoRef.isNotEmpty && File(photoRef).existsSync();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Passport Photo — ${therapist.legalName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 240,
              height: 260,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              clipBehavior: Clip.antiAlias,
              child: isFile
                  ? Image.file(File(photoRef), fit: BoxFit.cover)
                  : isUrl
                  ? Image.network(
                photoRef,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _passportPlaceholder(photoRef),
              )
                  : _passportPlaceholder(photoRef),
            ),
            const SizedBox(height: 12),
            Text(
              'License: ${therapist.licenseNumber}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _passportPlaceholder(String fileName) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.badge_outlined, size: 54, color: Color(0xFF4F46E5)),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            fileName.isEmpty ? 'No image attached' : fileName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.repository.currentAdmin;
    final adminTitle = admin != null ? admin.pseudonym : 'Admin Console';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings_outlined,
                color: Color(0xFF4F46E5), size: 22),
            const SizedBox(width: 8),
            Text(
              adminTitle,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Configure Supabase Database',
            onPressed: _showSupabaseConfigDialog,
            icon: const Icon(Icons.cloud_sync_outlined,
                color: Color(0xFF4F46E5)),
          ),
          if (admin != null)
            IconButton(
              tooltip: 'Sign Out Admin',
              onPressed: () {
                widget.repository.logoutAdmin();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.logout, color: Color(0xFF64748B)),
            ),
          const SizedBox(width: 6),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4F46E5),
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF4F46E5),
          tabs: const [
            Tab(
              icon: Icon(Icons.verified_user_outlined, size: 18),
              text: 'Therapist Verifications',
            ),
            Tab(
              icon: Icon(Icons.security_outlined, size: 18),
              text: 'Access & Database Sync',
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.repository,
        builder: (context, _) {
          return TabBarView(
            controller: _tabController,
            children: [
              _buildVerificationTab(),
              _buildAccessControlTab(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVerificationTab() {
    final all = widget.repository.allTherapists;
    final pendingCount = all
        .where((t) => t.verificationStatus == VerificationStatus.pending)
        .length;
    final approvedCount = all
        .where((t) => t.verificationStatus == VerificationStatus.approved)
        .length;

    final filtered = all.where((t) {
      if (_statusFilter == 'pending') {
        return t.verificationStatus == VerificationStatus.pending;
      }
      if (_statusFilter == 'approved') {
        return t.verificationStatus == VerificationStatus.approved;
      }
      if (_statusFilter == 'rejected') {
        return t.verificationStatus == VerificationStatus.rejected;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Row
              Row(
                children: [
                  Expanded(
                    child: _summaryPill(
                      'Pending Review',
                      '$pendingCount',
                      const Color(0xFFD97706),
                      const Color(0xFFFEF3C7),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryPill(
                      'Approved & Live',
                      '$approvedCount',
                      const Color(0xFF16A34A),
                      const Color(0xFFDCFCE7),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryPill(
                      'Total Submissions',
                      '${all.length}',
                      const Color(0xFF4F46E5),
                      const Color(0xFFE0E7FF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Filter Chips
              Wrap(
                spacing: 8,
                children: [
                  _filterChip('all', 'All (${all.length})'),
                  _filterChip('pending', 'Pending ($pendingCount)'),
                  _filterChip('approved', 'Approved ($approvedCount)'),
                  _filterChip(
                    'rejected',
                    'Rejected (${all.length - pendingCount - approvedCount})',
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (filtered.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.fact_check_outlined,
                          size: 40, color: Color(0xFF94A3B8)),
                      const SizedBox(height: 12),
                      const Text(
                        'No Therapist Applications in This View',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Therapists who submit their Legal Name, Email, License Number, and Passport Photo will appear here for verification.',
                        textAlign: TextAlign.center,
                        style:
                        TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pushNamed(
                            context, '/therapist-register'),
                        icon: const Icon(Icons.person_add_alt_1_outlined,
                            size: 18),
                        label: const Text('Open Therapist Registration'),
                      ),
                    ],
                  ),
                )
              else
                ...filtered.map(_buildVerificationCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationCard(Therapist t) {
    final statusColor = switch (t.verificationStatus) {
      VerificationStatus.pending => const Color(0xFFD97706),
      VerificationStatus.approved => const Color(0xFF16A34A),
      VerificationStatus.rejected => const Color(0xFFDC2626),
    };

    final statusBg = switch (t.verificationStatus) {
      VerificationStatus.pending => const Color(0xFFFEF3C7),
      VerificationStatus.approved => const Color(0xFFDCFCE7),
      VerificationStatus.rejected => const Color(0xFFFEE2E2),
    };

    final statusLabel = switch (t.verificationStatus) {
      VerificationStatus.pending => 'PENDING APPROVAL',
      VerificationStatus.approved => 'APPROVED & ACTIVE',
      VerificationStatus.rejected => 'REJECTED',
    };

    final photoRef = t.passportPhotoRef.trim();
    final hasRealPhoto = photoRef.isNotEmpty && File(photoRef).existsSync();

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.legalName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Email: ${t.email.isEmpty ? 'N/A' : t.email} • Pseudonym: ${t.pseudonym} • Track: ${t.therapyCategory.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // KYC Details Box: Name, Email, License Number, Passport Photo Preview
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _kycRow(Icons.person_outline, 'Legal Name', t.legalName),
                const Divider(height: 18, color: Color(0xFFE2E8F0)),
                _kycRow(Icons.email_outlined, 'Official Email',
                    t.email.isEmpty ? 'Not provided' : t.email),
                const Divider(height: 18, color: Color(0xFFE2E8F0)),
                _kycRow(
                    Icons.badge_outlined, 'License Number', t.licenseNumber),
                const Divider(height: 18, color: Color(0xFFE2E8F0)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          if (hasRealPhoto)
                            Container(
                              width: 42,
                              height: 42,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: const Color(0xFFCBD5E1)),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.file(File(photoRef),
                                  fit: BoxFit.cover),
                            )
                          else
                            const Icon(Icons.photo_camera_front_outlined,
                                size: 20, color: Color(0xFF475569)),
                          const SizedBox(width: 6),
                          const Text(
                            'Passport Photo:',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              t.passportPhotoRef,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showPassportPreview(t),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text('Inspect Photo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Step 1: Manual Government Verification Checkbox
          Container(
            decoration: BoxDecoration(
              color: t.govtVerified
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: t.govtVerified
                    ? const Color(0xFFBBF7D0)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: CheckboxListTile(
              value: t.govtVerified,
              activeColor: const Color(0xFF16A34A),
              onChanged: (val) {
                widget.repository.toggleGovtVerification(t.id, val ?? false);
              },
              title: const Text(
                'Manual Government Verification Complete',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              subtitle: Text(
                t.govtVerified
                    ? 'License ${t.licenseNumber} confirmed against government registry.'
                    : 'Verify license ${t.licenseNumber} & passport photo against government portal before approving.',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
            ),
          ),

          if (t.rejectionReason != null) ...[
            const SizedBox(height: 10),
            Text(
              'Rejection Note: ${t.rejectionReason}',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Step 2: Admin Approval Actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: t.govtVerified &&
                      t.verificationStatus != VerificationStatus.approved
                      ? () => widget.repository.approveTherapist(t.id)
                      : null,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    t.verificationStatus == VerificationStatus.approved
                        ? 'Admin Approved'
                        : 'Approve Therapist',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: t.verificationStatus == VerificationStatus.rejected
                      ? () => widget.repository.resetTherapistToPending(t.id)
                      : () => _showRejectDialog(t),
                  icon: Icon(
                    t.verificationStatus == VerificationStatus.rejected
                        ? Icons.refresh
                        : Icons.cancel_outlined,
                    size: 18,
                  ),
                  label: Text(
                    t.verificationStatus == VerificationStatus.rejected
                        ? 'Re-open Review'
                        : 'Reject Application',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kycRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF475569)),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccessControlTab() {
    final repo = widget.repository;
    final isSupabaseLive = SupabaseService.instance.isInitialized;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Supabase Backend Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isSupabaseLive
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSupabaseLive
                        ? const Color(0xFFBBF7D0)
                        : const Color(0xFFC7D2FE),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSupabaseLive
                          ? Icons.cloud_done
                          : Icons.cloud_off_outlined,
                      color: isSupabaseLive
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF4F46E5),
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isSupabaseLive
                                ? 'Supabase Backend Connected & Live'
                                : 'Supabase Backend Standby (Local Mode Active)',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSupabaseLive
                                ? 'Syncing therapists, programs, and chat messages live to PostgreSQL.'
                                : 'App operates seamlessly locally. Tap settings to configure cloud Supabase.',
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF475569)),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _showSupabaseConfigDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Settings'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Platform Access & Gatekeeping Controls',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Control who can onboard, submit credentials, or create community spaces in real time.',
                style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 16),

              _accessSwitchCard(
                title: 'Allow Anonymous Client Signups',
                subtitle:
                'Enable or pause new client onboarding from the Welcome screen.',
                value: repo.allowNewUserSignups,
                onChanged: repo.setAllowNewUserSignups,
                icon: Icons.person_add_outlined,
              ),
              _accessSwitchCard(
                title: 'Allow Therapist Credential Applications',
                subtitle:
                'Permit new practitioners to submit licenses and passport photos for review.',
                value: repo.allowTherapistApplications,
                onChanged: repo.setAllowTherapistApplications,
                icon: Icons.medical_services_outlined,
              ),
              _accessSwitchCard(
                title: 'Allow Peer Support Circle Creation',
                subtitle:
                'Allow members to create new anonymous peer support rooms.',
                value: repo.allowPeerCircles,
                onChanged: repo.setAllowPeerCircles,
                icon: Icons.groups_outlined,
              ),
              _accessSwitchCard(
                title: 'Platform Maintenance Lockdown',
                subtitle:
                'Temporarily restrict client entry while performing security audits.',
                value: repo.maintenanceMode,
                onChanged: repo.setMaintenanceMode,
                icon: Icons.lock_person_outlined,
                isDanger: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accessSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
    bool isDanger = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDanger && value
              ? const Color(0xFFFECACA)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeThumbColor:
        isDanger ? const Color(0xFFDC2626) : const Color(0xFF4F46E5),
        secondary: Icon(
          icon,
          color: isDanger ? const Color(0xFFDC2626) : const Color(0xFF4F46E5),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
      ),
    );
  }

  Widget _summaryPill(String label, String count, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final selected = _statusFilter == id;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: const Color(0xFFEEF2FF),
      onSelected: (_) => setState(() => _statusFilter = id),
    );
  }
}
