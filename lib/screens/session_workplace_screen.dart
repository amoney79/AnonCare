import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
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
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late WebRtcCallService _callService;
  bool _showSafetyMenu = false;

  String get _roomId =>
      widget.therapist?.id ?? widget.peerGroup?.id ?? widget.therapyType;

  String get _counterpartName =>
      widget.therapist?.pseudonym ??
          widget.peerGroup?.name ??
          'Support Member';

  @override
  void initState() {
    super.initState();
    _callService = WebRtcCallService(widget.service.client, _roomId);
    _initWebRtc();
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
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() {});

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
                            'Live Supabase Realtime + WebRTC',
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
                stream: widget.service.streamRoomMessages(_roomId),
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
                      final isMe =
                          msg.senderName == widget.userProfile.pseudonym;

                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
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
                    onPressed: _messageController.text.trim().isNotEmpty
                        ? _sendMessage
                        : null,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                    ),
                    icon: const Icon(Icons.send, color: Colors.white),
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