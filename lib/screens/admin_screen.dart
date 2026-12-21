import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class AdminScreen extends StatefulWidget {
  final AdminProfile adminProfile;
  final SupabaseService service;

  const AdminScreen({
    super.key,
    required this.adminProfile,
    required this.service,
  });

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showRejectDialog(Therapist therapist) {
    final reasonController = TextEditingController(
      text: 'License number could not be verified in government registry.',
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
            onPressed: () async {
              await widget.service.rejectTherapist(
                therapist.id,
                reasonController.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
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

  void _showPassportModal(Therapist t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Profile Photo — ${t.legalName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: PassportImagePreview(
                photoUrl: t.passportPhotoUrl,
                service: widget.service,
                width: 260,
                height: 240,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'License: ${t.licenseNumber}',
              style: const TextStyle(fontWeight: FontWeight.w600),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings_outlined,
                color: Color(0xFF4F46E5)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Admin Governance Console',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  'Active Pseudonym: ${widget.adminProfile.pseudonym}',
                  style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF4F46E5),
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4F46E5),
          tabs: const [
            Tab(
              icon: Icon(Icons.verified_user_outlined, size: 18),
              text: 'Therapist Verifications',
            ),
            Tab(
              icon: Icon(Icons.security_outlined, size: 18),
              text: 'App Access Controls',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildVerificationTab(),
          _buildAccessControlsTab(),
        ],
      ),
    );
  }

  Widget _buildVerificationTab() {
    return StreamBuilder<List<Therapist>>(
      stream: widget.service.streamAllTherapists(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final all = snapshot.data ?? [];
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
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      _chip('all', 'All (${all.length})'),
                      _chip(
                        'pending',
                        'Pending (${all.where((t) => t.verificationStatus == VerificationStatus.pending).length})',
                      ),
                      _chip(
                        'approved',
                        'Approved (${all.where((t) => t.verificationStatus == VerificationStatus.approved).length})',
                      ),
                      _chip(
                        'rejected',
                        'Rejected (${all.where((t) => t.verificationStatus == VerificationStatus.rejected).length})',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (filtered.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('No therapist submissions found.'),
                      ),
                    )
                  else
                    ...filtered.map(_buildTherapistVerificationCard),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTherapistVerificationCard(Therapist t) {
    final isApproved = t.verificationStatus == VerificationStatus.approved;
    final isRejected = t.verificationStatus == VerificationStatus.rejected;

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
            children: [
              // Live Profile Photo Thumbnail
              GestureDetector(
                onTap: () => _showPassportModal(t),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: PassportImagePreview(
                    photoUrl: t.passportPhotoUrl,
                    service: widget.service,
                    width: 64,
                    height: 64,
                  ),
                ),
              ),
              const SizedBox(width: 14),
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
                    Text(
                      'License: ${t.licenseNumber}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                    Text(
                      'Pseudonym: ${t.pseudonym} • ${t.therapyCategory.toUpperCase()}',
                      style: const TextStyle(
                          fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _showPassportModal(t),
                icon: const Icon(Icons.zoom_in, size: 18),
                label: const Text('Profile Photo'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Manual Government Verification Checkbox
          Material(
            color: t.govtVerified
                ? const Color(0xFFF0FDF4)
                : const Color(0xFFFFFBEB),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: t.govtVerified
                    ? const Color(0xFFBBF7D0)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: CheckboxListTile(
              value: t.govtVerified,
              activeColor: const Color(0xFF16A34A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onChanged: (val) =>
                  widget.service.setGovtVerified(t.id, val ?? false),
              title: const Text(
                'Manual Government Registry Verification',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                t.govtVerified
                    ? 'Verified against Government Practitioner Registry.'
                    : 'Confirm Name (${t.legalName}), License (${t.licenseNumber}), and Profile Photo against government records.',
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),

          if (t.rejectionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Rejection Reason: ${t.rejectionReason}',
              style: const TextStyle(
                  color: Color(0xFFDC2626), fontWeight: FontWeight.w500),
            ),
          ],
          const SizedBox(height: 14),

          // Admin Approval Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: t.govtVerified && !isApproved
                      ? () => widget.service.approveTherapist(t.id)
                      : null,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(isApproved ? 'Approved' : 'Admin Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isRejected
                      ? () => widget.service.resetTherapistToPending(t.id)
                      : () => _showRejectDialog(t),
                  icon: Icon(
                      isRejected ? Icons.refresh : Icons.cancel_outlined,
                      size: 18),
                  label: Text(isRejected ? 'Re-open' : 'Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccessControlsTab() {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final s = widget.service;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                children: [
                  _switchTile(
                    'Allow New Anonymous Client Signups',
                    'Enable or pause client onboarding on the Welcome screen.',
                    s.allowNewUserSignups,
                        (v) => s.updatePlatformSetting('allow_new_user_signups', v),
                  ),
                  _switchTile(
                    'Allow Therapist Applications',
                    'Permit new practitioners to submit KYC credentials.',
                    s.allowTherapistApplications,
                        (v) => s.updatePlatformSetting(
                        'allow_therapist_applications', v),
                  ),
                  _switchTile(
                    'Allow Peer Support Circle Creation',
                    'Allow members to create new anonymous peer rooms.',
                    s.allowPeerCircles,
                        (v) => s.updatePlatformSetting('allow_peer_circles', v),
                  ),
                  _switchTile(
                    'Platform Maintenance Lockdown',
                    'Restrict client access during maintenance or audits.',
                    s.maintenanceMode,
                        (v) => s.updatePlatformSetting('maintenance_mode', v),
                    isDanger: true,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _switchTile(
      String title,
      String sub,
      bool val,
      ValueChanged<bool> onChanged, {
        bool isDanger = false,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        child: SwitchListTile(
          value: val,
          onChanged: onChanged,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          activeThumbColor:
          isDanger ? const Color(0xFFDC2626) : const Color(0xFF4F46E5),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(sub, style: const TextStyle(fontSize: 13)),
        ),
      ),
    );
  }

  Widget _chip(String id, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _statusFilter == id,
      onSelected: (_) => setState(() => _statusFilter = id),
    );
  }
}

class PassportImagePreview extends StatelessWidget {
  final String photoUrl;
  final SupabaseService service;
  final double width;
  final double height;

  const PassportImagePreview({
    super.key,
    required this.photoUrl,
    required this.service,
    this.width = 64,
    this.height = 64,
  });

  @override
  Widget build(BuildContext context) {
    if (photoUrl.isEmpty) {
      return _fallback();
    }

    if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
      return Image.network(
        photoUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    return FutureBuilder<String>(
      future: service.getPassportSignedUrl(photoUrl),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: width,
            height: height,
            color: const Color(0xFFF1F5F9),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final resolvedUrl = snapshot.data;
        if (resolvedUrl != null &&
            (resolvedUrl.startsWith('http://') ||
                resolvedUrl.startsWith('https://'))) {
          return Image.network(
            resolvedUrl,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(),
          );
        }
        return _fallback();
      },
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFEEF2FF),
      alignment: Alignment.center,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.badge_outlined, color: Color(0xFF4F46E5), size: 26),
          SizedBox(height: 4),
          Text(
            'Profile Photo Attached',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF312E81)),
          ),
        ],
      ),
    );
  }
}