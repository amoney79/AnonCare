import 'dart:ui';

import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class AdminScreen  extends StatefulWidget {
  final AppStateRepository repository;

  const AdminScreen ({
    super.key,
    required this.repository,
});
  
  @override
  State<AdminScreen> createState() => _AdminScreenState();
  }

class _AdminScreenState extends State<AdminScreen>
with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _statusFilter = 'all'; // 'all', 'pending', 'approved', 'rejected'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  void _showRejectDialog(Therapist therapist) {
    final reasonController = TextEditingController(
      text: 'Licence number could not be matched in government registry.',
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
                      ? 'Rejected during review.'
                        : reasonController.text.trim(),
                  );
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Confirm Reject')
                ),
          ],
        ),
    );
void _showPassportPreview(Therapist therapist) {
  final isUrl = therapist.passportPhotoRef.startsWith('http');
  showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Passport Phoo - ${therapist.legalName}'),
        content: Column(
          mainAxisSize:  MainAxisSize.min,
          children: [
            Container(
              width: 220,
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              clipBehavior: Clip.antiAlias,
              child: isUrl
                  ? Image.network(
                therapist.passportPhotoRef,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _passportPlaceholder(
                  therapist.passportPhotoRef,
                ),
              )
                  : _passportPlaceholder(therapist.passportPhotoRef),
            ),
            const SizedBox(height: 16),
            Text(
              'License: ${therapist.licenceNumber}',
              style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF224155),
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
Widget _passporttPlaceholder( String fileName) {
  return Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Icon(Icons.badge_outlined, size: 54, color: Color(0xFF4F46E5)),
      const SizedBox(height: 10),
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          fileName,
          textAlign: TextAlign.center,
          style: const TextStyle( fontSize: 12, color: Color(0xFF475569)),
        ),
      )
    ],
  );
}
@override
    Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Row(
        children: [
          Icon(Icons.admin_panel_settings_outlined,
            color: Color(0xFF4F46E5),size: 22),
      SizedBox(width: 8),
      Text(
        'Admin Console',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
          ),
        ],
      ),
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
          text: 'App Access Controls',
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
    Widget_buildVerificationTab() {
  final all = widget.repository.allTherapists;
  final pendingCount = all
  .where((t) => t.verificationStatus == VerificationStatus.pending)
  .length;
  final approvedCount = all
  .where((t) => t.verificationStatus == VerificationSttatus.approved)
      .length;

  final filtered = all.where((t) {
    if(_statusFilter == 'pending') {
      return t.verificationStatus == VerificationSStatus.pending;
      }
    if (_statusFilter == 'approved' ) {
      return t.verificationStatus == VerificationStatus.approved;
    }
    if (_statusFilter == 'rejected') {
      return t.verificationStatus == VerificationStatus.rejected;
    }
    return true;
      }).toList();
  
  return SingleChildScrollView(
    padding: const EdgeInsets.symmetric(
        horizontal: 20, vertical: 24),
    child: Center(
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment:  CrossAxisAlignment.start,
          children: [
            //summary Row
            Row(
              children: [
                Expanded(
                  child: _summaryPill(
                    'Pending Review',
                    '$pendingCount',
                    const Color(0xFFD97706),
                    const Color(0xFFFEF3C7)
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
                      const Color(0xFFE0e7FF),
                    ),
                ),
              ],
            ),
            const sizedBox(height: 24),
            
            //Filter Chips
            Wrap(
              spacing: 8,
              children: [
                _filterChip('all','All (${all.length}'),
                _filterChip('pending', 'Pending($pendingCount)'),
                _filterChip('approved', 'Approved ($approvedCount)'),
                _filterChip('rejected', 'Rejected (${all.length - pendingCount- approvedCount})'
                ),
                
              ],
            ),
             const sizedBox(height: 20),
            
            if(filtered.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(36),
              )
          ],
        ),
      ),
    ),
  );
    }

  }



  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    throw UnimplementedError();
  }

  _passportPlaceholder(passportPhotoRef) {
  }

  _buildVerificationTab() {}
}
_buildAccessControlTab() {}



