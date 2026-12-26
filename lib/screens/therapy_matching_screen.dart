import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

typedef StartSessionCallback = void Function({
Therapist? therapist,
PeerGroup? peerGroup,
String sessionFormat,
});

class TherapyMatchingScreen extends StatefulWidget {
  final UserProfile userProfile;
  final String therapyType;
  final SupabaseService service;
  final StartSessionCallback onStartSession;
  final VoidCallback onBack;

  const TherapyMatchingScreen({
    super.key,
    required this.userProfile,
    required this.therapyType,
    required this.service,
    required this.onStartSession,
    required this.onBack,
  });

  @override
  State<TherapyMatchingScreen> createState() => _TherapyMatchingScreenState();
}

class _TherapyMatchingScreenState extends State<TherapyMatchingScreen> {
  String? _selectedTherapistId;
  String _selectedSessionType = 'chat';
  final Set<String> _joinedGroupsIds = {};
  bool _isJoiningGroup = false;
  String? _deletingGroupId;

  String get _prefsKey => 'joined_peer_groups_${widget.userProfile.id}';

  late Future<List<Therapist>> _therapistsFuture;
  late Future<List<PeerGroup>> _peerGroupsFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadJoinedGroups();
  }

  void _loadData() {
    _therapistsFuture =
        widget.service.fetchApprovedTherapists(widget.therapyType);
    _peerGroupsFuture = widget.service.fetchPeerGroups();
  }

  Future<void> _loadJoinedGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefsKey) ?? const [];
    if (!mounted) return;
    setState(() {
      _joinedGroupsIds
        ..clear()
        ..addAll(saved);
    });
  }

  Future<void> _markGroupJoined(String groupId) async {
    _joinedGroupsIds.add(groupId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, _joinedGroupsIds.toList());
    if (mounted) setState(() {});
  }

  Future<void> _removeGroupJoined(String groupId) async {
    _joinedGroupsIds.remove(groupId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, _joinedGroupsIds.toList());
    if (mounted) setState(() {});
  }

  bool _canDeleteGroup(PeerGroup group) {
    final isOwner = group.createdBy.trim().toLowerCase() ==
        widget.userProfile.pseudonym.trim().toLowerCase();
    return isOwner || widget.userProfile.isAdmin;
  }

  Future<void> _confirmAndDeleteGroup(PeerGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Support Circle?'),
        content: Text(
          'Delete "${group.name}"? This removes the circle and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingGroupId = group.id);
    try {
      await widget.service.client
          .from('peer_groups')
          .delete()
          .eq('id', group.id);
      await _removeGroupJoined(group.id);
      if (!mounted) return;
      setState(_loadData);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${group.name}".')),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete group: ${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete group: $e')),
      );
    } finally {
      if (mounted) setState(() => _deletingGroupId = null);
    }
  }

  void _showCreatePeerGroupDialog() {
    if (!widget.service.allowPeerCircles) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
          Text('Creating new peer circles is currently paused by Admin.'),
          backgroundColor: Color(0xFFD97706),
        ),
      );
      return;
    }

    final nameController = TextEditingController();
    final scheduleController = TextEditingController(text: 'Today at 7:00 PM');
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Peer Support Circle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Circle Name',
                  hintText: 'e.g., Evening Grounding Circle',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: scheduleController,
                decoration: const InputDecoration(
                  labelText: 'Session Schedule',
                  hintText: 'e.g., Today at 7:00 PM',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Topic & Description',
                  hintText: 'What will this group focus on?',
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
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              try {
                final inserted = await widget.service.client
                    .from('peer_groups')
                    .insert({
                  'name': name,
                  'created_by': widget.userProfile.pseudonym,
                  'members': 1,
                  'next_session': scheduleController.text.trim().isEmpty
                      ? 'Open Now'
                      : scheduleController.text.trim(),
                  'description': descController.text.trim().isEmpty
                      ? 'Peer-led anonymous support circle.'
                      : descController.text.trim(),
                })
                    .select()
                    .single();

                final createdId = inserted['id']?.toString();
                if (createdId != null) {
                  await _markGroupJoined(createdId);
                }
                if (!ctx.mounted || !mounted) return;
                Navigator.pop(ctx);
                setState(_loadData);
              } on PostgrestException catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('Could not create circle: ${e.message}')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Circle'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPeerSupport = widget.therapyType == 'peer';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 850),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.arrow_back,
                            color: Color(0xFF475569)),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isPeerSupport
                                  ? 'Peer Support Circles'
                                  : 'Find Your Therapist',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              isPeerSupport
                                  ? 'Join or create an anonymous community circle'
                                  : 'Match with government-verified licensed professionals',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(_loadData),
                        icon: const Icon(Icons.refresh,
                            color: Color(0xFF475569)),
                        tooltip: 'Refresh',
                      ),
                      if (isPeerSupport)
                        ElevatedButton.icon(
                          onPressed: _showCreatePeerGroupDialog,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('New'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 850),
                    child: Column(
                      children: [
                        if (isPeerSupport)
                          FutureBuilder<List<PeerGroup>>(
                            future: _peerGroupsFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(32),
                                  child: CircularProgressIndicator(),
                                );
                              }
                              final groups = snapshot.data ?? [];
                              if (groups.isEmpty) {
                                return _buildEmptyPeerGroupsCard();
                              }
                              return Column(
                                children:
                                groups.map(_buildPeerGroupCard).toList(),
                              );
                            },
                          )
                        else
                          FutureBuilder<List<Therapist>>(
                            future: _therapistsFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(32),
                                  child: CircularProgressIndicator(),
                                );
                              }
                              final therapists = snapshot.data ?? [];
                              if (therapists.isEmpty) {
                                return _buildEmptyTherapistsCard(context);
                              }
                              return Column(
                                children: therapists
                                    .map(_buildTherapistCard)
                                    .toList(),
                              );
                            },
                          ),
                        const SizedBox(height: 16),
                        // Safety Notice
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFC7D2FE)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.check_circle_outline,
                                  color: Color(0xFF4F46E5), size: 22),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Safety & Privacy Protected',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF312E81),
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      '• All sessions are end-to-end encrypted\n'
                                          '• Your identity remains anonymous throughout\n'
                                          '• Only government-verified & admin-approved therapists appear here\n'
                                          '• You can end any session at any time',
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.5,
                                        color: Color(0xFF4338CA),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPeerGroupsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFF0FDF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.groups_outlined,
                color: Color(0xFF16A34A), size: 28),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Peer Support Circles Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Start the first anonymous peer circle so others can join and share experiences.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _showCreatePeerGroupDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create Peer Circle'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTherapistsCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFEEF2FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_search_outlined,
                color: Color(0xFF4F46E5), size: 28),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Approved Therapists Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No practitioners under ${widget.therapyType.toUpperCase()} have completed government & admin verification yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () =>
                Navigator.pushNamed(context, '/therapist-register'),
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
            label: const Text('Register as Therapist'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeerGroupCard(PeerGroup group) {
    final isJoined = _joinedGroupsIds.contains(group.id);
    final canDelete = _canDeleteGroup(group);
    final isDeleting = _deletingGroupId == group.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
                      group.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${group.members} active ${group.members == 1 ? 'member' : 'members'} • Hosted by ${group.createdBy}',
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: _isJoiningGroup
                        ? null
                        : () async {
                      if (isJoined) {
                        widget.onStartSession(peerGroup: group);
                        return;
                      }
                      setState(() => _isJoiningGroup = true);
                      try {
                        await widget.service.joinPeerGroup(group);
                        await _markGroupJoined(group.id);
                        if (!mounted) return;
                        setState(_loadData);
                        widget.onStartSession(peerGroup: group);
                      } on PostgrestException catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'Could not join group: ${e.message}')),
                        );
                      } finally {
                        if (mounted) {
                          setState(() => _isJoiningGroup = false);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isJoined
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(isJoined ? 'Open Circle' : 'Join Group'),
                  ),
                  if (canDelete) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed:
                      isDeleting ? null : () => _confirmAndDeleteGroup(group),
                      tooltip: 'Delete Circle',
                      icon: isDeleting
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.delete_outline,
                          color: Color(0xFFDC2626)),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            group.description,
            style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 15, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Schedule: ${group.nextSession}',
                  style:
                  const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTherapistCard(Therapist therapist) {
    final isSelected = _selectedTherapistId == therapist.id;
    final displayName = therapist.legalName.isNotEmpty
        ? therapist.legalName
        : therapist.pseudonym;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? const Color(0xFF4F46E5) : const Color(0xFFE2E8F0),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Public Profile Photo
              ClipOval(
                child: Image.network(
                  therapist.passportPhotoUrl,
                  width: 58,
                  height: 58,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 58,
                    height: 58,
                    color: const Color(0xFFEEF2FF),
                    child: const Icon(Icons.person,
                        color: Color(0xFF4F46E5), size: 30),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified,
                            size: 17, color: Color(0xFF16A34A)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${therapist.specialty} • License #${therapist.licenseNumber}',
                      style: const TextStyle(
                          fontSize: 13.5, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${therapist.experience} experience',
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF64748B)),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star,
                                size: 16, color: Color(0xFFFACC15)),
                            const SizedBox(width: 4),
                            Text(
                              therapist.reviews == 0
                                  ? 'New'
                                  : '${therapist.rating} (${therapist.reviews})',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155)),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            therapist.availability,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            therapist.bio,
            style: const TextStyle(
                fontSize: 14, height: 1.5, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Session formats:',
                style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(width: 10),
              if (therapist.sessionTypes.contains('chat'))
                _formatBadge(Icons.chat_bubble_outline),
              if (therapist.sessionTypes.contains('audio'))
                _formatBadge(Icons.mic_none),
              if (therapist.sessionTypes.contains('video'))
                _formatBadge(Icons.videocam_outlined),
            ],
          ),
          const SizedBox(height: 16),
          if (isSelected) ...[
            const Divider(color: Color(0xFFE2E8F0)),
            const SizedBox(height: 12),
            const Text(
              'Select session format',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (therapist.sessionTypes.contains('chat'))
                  _formatSelectorButton(
                      'chat', 'Chat', Icons.chat_bubble_outline),
                if (therapist.sessionTypes.contains('audio'))
                  _formatSelectorButton('audio', 'Voice', Icons.mic_none),
                if (therapist.sessionTypes.contains('video'))
                  _formatSelectorButton(
                      'video', 'Video', Icons.videocam_outlined),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => widget.onStartSession(
                  therapist: therapist,
                  sessionFormat: _selectedSessionType,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Start ${_selectedSessionType.toUpperCase()} Session with $displayName',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => setState(() {
                  _selectedTherapistId = therapist.id;
                  _selectedSessionType = therapist.sessionTypes.isNotEmpty
                      ? therapist.sessionTypes.first
                      : 'chat';
                }),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F9),
                  foregroundColor: const Color(0xFF334155),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Select Therapist',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _formatBadge(IconData icon) {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: const Color(0xFF475569)),
    );
  }

  Widget _formatSelectorButton(String type, String label, IconData icon) {
    final active = _selectedSessionType == type;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          onTap: () => setState(() => _selectedSessionType = type),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFEEF2FF) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                active ? const Color(0xFF4F46E5) : const Color(0xFFCBD5E1),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: active
                      ? const Color(0xFF4338CA)
                      : const Color(0xFF334155),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: active
                        ? const Color(0xFF4338CA)
                        : const Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}