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
)
          ],
        ),
      )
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
}


