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


  }



  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    throw UnimplementedError();
  }
}
