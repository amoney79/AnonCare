import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';
import '../services/webrtc_call_services.dart';

class SessionWorkspaceScreen extends StatefulWidget {
  final UserProfile userProfile;
  final String therapyType;
  final Therapist? therapist;
  final PeerGroup? peerGroup;
  final String sessionFormat;
  final SupabaseService service;
  final VoidCallback onEndSession;

  const SessionWorkspaceScreen({
    super.key,
    required this.userProfile,
    required this.therapyType,
    this.therapist,
    this.peerGroup,
    this.sessionFormat = 'chat',
    required this.service,
    required this.onEndSession,
  });

  @override
  State<SessionWorkspaceScreen> createState() => _SessionWorkspaceScreenState();
}

class _SessionWorkspaceScreenState extends State<SessionWorkspaceScreen> {
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late WebRtcCallService _callService;
  late Stream<List<ChatMessage>> _messagesStream;
  bool _showSafetyMenu = false;
  bool _isSending = false;

  String get _roomId =>
      widget.therapist?.id ?? widget.peerGroup?.id ?? widget.therapyType;

  String get _counterpartName =>
      widget.therapist?.pseudonym ??
          widget.peerGroup?.name ??
          'Support Member';

  bool _isValidUuid(String value) => _uuidPattern.hasMatch(value.trim());

  @override
  void initState() {
    super.initState();
    _messagesStream = widget.service.streamRoomMessages(_roomId);
    _callService = WebRtcCallService(widget.service.client, _roomId);
    _initWebRtc();
  }

  @override
  void didUpdateWidget(covariant SessionWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldRoomId =
        oldWidget.therapist?.id ?? oldWidget.peerGroup?.id ?? oldWidget.therapyType;
    if (oldRoomId != _roomId) {
      _messagesStream = widget.service.streamRoomMessages(_roomId);
    }
  }

  Future<void> _initWebRtc() async {
    await _callService.initializeRenderers();
    if (widget.sessionFormat == 'video') {
      await _callService.startCall(video: true);
    } else if (widget.sessionFormat == 'audio') {
      await _callService.startCall(video: false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _callService.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await widget.service.sendRoomMessage(
        roomId: _roomId,
        senderName: widget.userProfile.pseudonym,
        isUser: widget.service.currentTherapist == null,
        content: text,
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: ${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _showMessageActions(ChatMessage message, bool isMe) async {
    final hasValidId = _isValidUuid(message.id);

    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isMe && hasValidId)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit'),
                onTap: () => Navigator.pop(ctx, 'edit'),
              ),
            ListTile(
              leading: const Icon(Icons.forward_outlined),
              title: const Text('Forward'),
              onTap: () => Navigator.pop(ctx, 'forward'),
            ),
            if (isMe && hasValidId)
              ListTile(
                leading: const Icon(Icons.delete_outline,
                    color: Color(0xFFDC2626)),
                title: const Text(
                  'Delete',
                  style: TextStyle(color: Color(0xFFDC2626)),
                ),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;

    if (action == 'edit') {
      final controller = TextEditingController(text: message.content);
      final updated = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit Message'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 4,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      controller.dispose();

      if (updated == null || updated.isEmpty || !mounted) return;

      try {
        final rows = await widget.service.client
            .from('session_messages')
            .update({'content': updated})
            .eq('id', message.id)
            .select();

        debugPrint('[MsgEdit] id=${message.id} rows=${rows.length}');
        if (rows.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Edit matched 0 rows (id: ${message.id}).'),
            ),
          );
        }
      } on PostgrestException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not edit message: ${e.message}')),
        );
      }
    } else if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete Message?'),
          content: const Text('This message will be permanently removed.'),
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

      try {
        final rows = await widget.service.client
            .from('session_messages')
            .delete()
            .eq('id', message.id)
            .select();

        debugPrint('[MsgDelete] id=${message.id} rows=${rows.length}');
        if (rows.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Delete matched 0 rows (id: ${message.id}).'),
            ),
          );
        }
      } on PostgrestException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete message: ${e.message}')),
        );
      }
    } else if (action == 'forward') {
      List<PeerGroup> groups = const [];
      try {
        groups = await widget.service.fetchPeerGroups();
      } on PostgrestException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load circles: ${e.message}')),
        );
        return;
      }

      if (!mounted) return;
      if (groups.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('No peer circles available to forward to.')),
        );
        return;
      }

      final targetGroup = await showDialog<PeerGroup>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Forward to Circle'),
          children: groups
              .map(
                (g) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, g),
              child: Text(g.name),
            ),
          )
              .toList(),
        ),
      );

      if (targetGroup == null || !mounted) return;

      try {
        await widget.service.sendRoomMessage(
          roomId: targetGroup.id,
          senderName: widget.userProfile.pseudonym,
          isUser: widget.service.currentTherapist == null,
          content: message.content,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Forwarded to ${targetGroup.name}.')),
        );
      } on PostgrestException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not forward message: ${e.message}')),
        );
      }
    }
  }

  Future<void> _finishSession() async {
    await _callService.endCall();
    widget.service.recordSessionCompleted();
    if (!mounted) return;
    widget.onEndSession();
  }

  @override
  Widget build(BuildContext context) {
    final headerTitle = widget.therapist != null
        ? 'Session with ${widget.therapist!.pseudonym}'
        : widget.peerGroup?.name ?? 'Peer Support Session';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: _finishSession,
                        icon: const Icon(Icons.arrow_back),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            headerTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            'Online',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _showSafetyMenu = !_showSafetyMenu),
                    icon: const Icon(Icons.error_outline,
                        size: 16, color: Color(0xFFB91C1C)),
                    label: const Text('Safety',
                        style: TextStyle(color: Color(0xFFB91C1C))),
                  ),
                ],
              ),
            ),

            if (_showSafetyMenu)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                color: const Color(0xFFFEF2F2),
                child: const Text(
                  'Crisis Support: Call 988 (Lifeline) or 1199 (Kenya Red Cross). You may end this session at any time.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF991B1B)),
                ),
              ),

            // Live WebRTC Video & Voice Call Stage
            ListenableBuilder(
              listenable: _callService,
              builder: (context, _) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border:
                    Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Column(
                    children: [
                      if (_callService.isInCall && _callService.isVideoCall)
                        SizedBox(
                          height: 200,
                          child: Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    color: Colors.black87,
                                    child: RTCVideoView(
                                      _callService.remoteRenderer,
                                      objectFit: RTCVideoViewObjectFit
                                          .RTCVideoViewObjectFitCover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 110,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    color: Colors.black54,
                                    child: RTCVideoView(
                                      _callService.localRenderer,
                                      mirror: true,
                                      objectFit: RTCVideoViewObjectFit
                                          .RTCVideoViewObjectFitCover,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_callService.isInCall) ...[
                        const SizedBox(height: 8),
                        Text(
                          _callService.callStatus,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!_callService.isInCall) ...[
                            ElevatedButton.icon(
                              onPressed: () =>
                                  _callService.startCall(video: false),
                              icon: const Icon(Icons.call, size: 18),
                              label: const Text('Start Voice Call'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  _callService.startCall(video: true),
                              icon: const Icon(Icons.videocam, size: 18),
                              label: const Text('Start Video Call'),
                            ),
                          ] else ...[
                            IconButton.filledTonal(
                              onPressed: _callService.toggleMute,
                              icon: Icon(_callService.isMuted
                                  ? Icons.mic_off
                                  : Icons.mic),
                            ),
                            const SizedBox(width: 12),
                            if (_callService.isVideoCall)
                              IconButton.filledTonal(
                                onPressed: _callService.toggleCamera,
                                icon: Icon(_callService.isCameraOff
                                    ? Icons.videocam_off
                                    : Icons.videocam),
                              ),
                            const SizedBox(width: 12),
                            IconButton.filled(
                              style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC2626)),
                              onPressed: () => _callService.endCall(),
                              icon: const Icon(Icons.call_end,
                                  color: Colors.white),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),

            // Live Supabase Realtime Chat Stream
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: _messagesStream,
                builder: (context, snapshot) {
                  final messages = snapshot.data ?? [];

                  if (messages.isEmpty) {
                    return Center(
                      child: Text(
                        'End-to-end encrypted room with $_counterpartName.\nSend a message to start chatting live.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF64748B)),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderName == widget.userProfile.pseudonym;

                      return Align(
                        alignment:
                        isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => _showMessageActions(msg, isMe),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            constraints: const BoxConstraints(maxWidth: 320),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? const Color(0xFF4F46E5)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.senderName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isMe
                                        ? Colors.white70
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  msg.content,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isMe
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Message Input Bar
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Type an encrypted message...',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed:
                    (_messageController.text.trim().isNotEmpty && !_isSending)
                        ? _sendMessage
                        : null,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                    ),
                    icon: _isSending
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.send, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}