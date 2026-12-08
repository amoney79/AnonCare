import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class SessionWorkspaceScreen extends StatefulWidget {
  final UserProfile userProfile;
  final String therapyType;
  final Therapist? therapist;
  final PeerGroup? peerGroup;
  final String sessionFormat; // 'chat', 'audio', 'video'
  final AppStateRepository repository;
  final VoidCallback onEndSession;

  const SessionWorkspaceScreen({
    super.key,
    required this.userProfile,
    required this.therapyType,
    this.therapist,
    this.peerGroup,
    this.sessionFormat = 'chat',
    required this.repository,
    required this.onEndSession,
  });

  @override
  State<SessionWorkspaceScreen> createState() => _SessionWorkspaceScreenState();
}

class _SessionWorkspaceScreenState extends State<SessionWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _showSafetyMenu = false;
  bool _isMuted = false;
  bool _isVideoOff = false;
  bool _sendAsCounterpart = false;

  late AnimationController _waveController;

  String get _roomId =>
      widget.therapist?.id ?? widget.peerGroup?.id ?? widget.therapyType;

  String get _counterpartName =>
      widget.therapist?.pseudonym ??
          widget.peerGroup?.name ??
          'Support Member';

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final isUserMessage = !_sendAsCounterpart;
    widget.repository.sendMessage(
      _roomId,
      ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderName: isUserMessage
            ? widget.userProfile.pseudonym
            : _counterpartName,
        isUser: isUserMessage,
        content: text,
        timestamp: DateTime.now(),
      ),
    );
    _messageController.clear();
    setState(() {});
    _scrollToBottom();
  }

  void _scrollToBottom() {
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

  void _finishAndExit() {
    widget.repository.recordCompletedSession();

    if (widget.therapist == null) {
      widget.onEndSession();
      return;
    }

    double selectedRating = 5.0;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Rate Session with ${widget.therapist!.pseudonym}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your anonymous feedback updates this practitioner’s live rating.',
                style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final starVal = (i + 1).toDouble();
                  return IconButton(
                    onPressed: () =>
                        setDialogState(() => selectedRating = starVal),
                    icon: Icon(
                      starVal <= selectedRating
                          ? Icons.star
                          : Icons.star_border,
                      color: const Color(0xFFFACC15),
                      size: 30,
                    ),
                  );
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onEndSession();
              },
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.repository
                    .rateTherapist(widget.therapist!.id, selectedRating);
                Navigator.pop(ctx);
                widget.onEndSession();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
              ),
              child: const Text('Submit Rating'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = widget.sessionFormat == 'video';
    final isAudio = widget.sessionFormat == 'audio';
    final headerTitle = widget.therapist != null
        ? 'Session with ${widget.therapist!.pseudonym}'
        : widget.peerGroup?.name ?? 'Peer Support Session';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.repository,
          builder: (context, _) {
            final messages = widget.repository.getMessages(_roomId);

            return Column(
              children: [
                // Header
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border:
                    Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: _finishAndExit,
                                  icon: const Icon(Icons.arrow_back,
                                      color: Color(0xFF475569)),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        headerTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF16A34A),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              'Encrypted • ${widget.sessionFormat.toUpperCase()}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF16A34A),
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
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () => setState(
                                    () => _showSafetyMenu = !_showSafetyMenu),
                            icon: const Icon(Icons.error_outline,
                                size: 16, color: Color(0xFFB91C1C)),
                            label: const Text(
                              'Safety',
                              style: TextStyle(
                                  fontSize: 13, color: Color(0xFFB91C1C)),
                            ),
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFFEF2F2),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_showSafetyMenu)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Safety & Crisis Support',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF7F1D1D),
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                "• If you're in crisis, call 988 (Suicide & Crisis Lifeline)\n"
                                    '• You can end this session at any time\n'
                                    '• Report any concerns to our moderation team',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Video / Audio Live Canvas (When in Video or Audio session mode)
                if (isVideo || isAudio) _buildMediaStreamCanvas(isVideo, isAudio),

                // Media Control Bar
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border:
                    Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _controlCircleButton(
                        icon: _isMuted ? Icons.mic_off : Icons.mic,
                        bg: _isMuted ? const Color(0xFFFEE2E2) : Colors.white,
                        fg: _isMuted
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF334155),
                        onTap: () => setState(() => _isMuted = !_isMuted),
                      ),
                      const SizedBox(width: 16),
                      _controlCircleButton(
                        icon: _isVideoOff ? Icons.videocam_off : Icons.videocam,
                        bg: _isVideoOff
                            ? const Color(0xFFFEE2E2)
                            : Colors.white,
                        fg: _isVideoOff
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF334155),
                        onTap: () => setState(() => _isVideoOff = !_isVideoOff),
                      ),
                      const SizedBox(width: 16),
                      _controlCircleButton(
                        icon: Icons.call_end,
                        bg: const Color(0xFFDC2626),
                        fg: Colors.white,
                        onTap: _finishAndExit,
                      ),
                    ],
                  ),
                ),

                // Live Chat Messages List
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20),
                    children: [
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_outlined,
                                  size: 15, color: Color(0xFF166534)),
                              SizedBox(width: 6),
                              Text(
                                'Messages are end-to-end encrypted',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (messages.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 36),
                          child: Column(
                            children: [
                              const Icon(Icons.lock_outline,
                                  size: 36, color: Color(0xFF94A3B8)),
                              const SizedBox(height: 12),
                              Text(
                                'Session active with $_counterpartName',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Send a message below to converse in real-time.',
                                style: TextStyle(
                                    fontSize: 13, color: Color(0xFF94A3B8)),
                              ),
                            ],
                          ),
                        )
                      else
                        ...messages.map(_buildMessageRow),
                    ],
                  ),
                ),

                // Message Input Bar + Interactive Role Switcher
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Column(
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          const Text(
                            'Replying as:',
                            style: TextStyle(
                                fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          ChoiceChip(
                            label: Text(widget.userProfile.pseudonym),
                            selected: !_sendAsCounterpart,
                            onSelected: (_) =>
                                setState(() => _sendAsCounterpart = false),
                          ),
                          ChoiceChip(
                            label: Text(_counterpartName),
                            selected: _sendAsCounterpart,
                            onSelected: (_) =>
                                setState(() => _sendAsCounterpart = true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              minLines: 1,
                              maxLines: 4,
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _sendMessage(),
                              decoration: InputDecoration(
                                hintText: _sendAsCounterpart
                                    ? 'Write message as $_counterpartName...'
                                    : 'Write message as ${widget.userProfile.pseudonym}...',
                                hintStyle:
                                const TextStyle(color: Color(0xFF94A3B8)),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFE2E8F0)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFF4F46E5), width: 1.5),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Material(
                            color: _messageController.text.trim().isNotEmpty
                                ? const Color(0xFF4F46E5)
                                : const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              onTap: _messageController.text.trim().isNotEmpty
                                  ? _sendMessage
                                  : null,
                              borderRadius: BorderRadius.circular(10),
                              child: const Padding(
                                padding: EdgeInsets.all(12),
                                child: Icon(Icons.send,
                                    color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMediaStreamCanvas(bool isVideo, bool isAudio) {
    return Container(
      width: double.infinity,
      height: isVideo ? 200 : 110,
      color: const Color(0xFF0F172A),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isVideo && !_isVideoOff)
          // Video Canvas Stream View
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
                ),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.videocam, size: 48, color: Colors.white70),
                  const SizedBox(height: 8),
                  Text(
                    'Live Encrypted Video Stream — $_counterpartName',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          else
          // Audio Voice Soundwave Canvas
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, _) {
                final scale = _waveController.value;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isMuted
                          ? 'Microphone Muted'
                          : 'Live Voice Stream Active',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 16),
                    if (!_isMuted)
                      Row(
                        children: List.generate(5, (index) {
                          final height = 12.0 + (index % 3 == 0 ? 24 * scale : 16 * (1 - scale));
                          return Container(
                            width: 5,
                            height: height,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF22C55E),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }),
                      ),
                  ],
                );
              },
            ),

          // User PIP thumbnail for Video Mode
          if (isVideo && !_isVideoOff)
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                width: 76,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                alignment: Alignment.center,
                child: Text(
                  getAvatarEmoji(widget.userProfile.avatar),
                  style: const TextStyle(fontSize: 30),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _controlCircleButton({
    required IconData icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bg,
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(icon, color: fg, size: 20),
        ),
      ),
    );
  }

  Widget _buildMessageRow(ChatMessage msg) {
    final avatarWidget = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: msg.isUser ? const Color(0xFFE0E7FF) : const Color(0xFFF3E8FF),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        msg.isUser ? getAvatarEmoji(widget.userProfile.avatar) : '👨‍⚕️',
        style: const TextStyle(fontSize: 18),
      ),
    );

    final bubbleWidget = Flexible(
      child: Column(
        crossAxisAlignment:
        msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 3, left: 6, right: 6),
            child: Text(
              msg.senderName,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: msg.isUser
                  ? const Color(0xFF4F46E5)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              msg.content,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: msg.isUser ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _formatTime(msg.timestamp),
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () =>
                    widget.repository.toggleSaveMessageResource(_roomId, msg.id),
                child: Row(
                  children: [
                    Icon(
                      msg.isSavedResource
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      size: 14,
                      color: msg.isSavedResource
                          ? const Color(0xFF4F46E5)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      msg.isSavedResource ? 'Saved' : 'Save note',
                      style: TextStyle(
                        fontSize: 11,
                        color: msg.isSavedResource
                            ? const Color(0xFF4F46E5)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
        msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: msg.isUser
            ? [bubbleWidget, const SizedBox(width: 10), avatarWidget]
            : [avatarWidget, const SizedBox(width: 10), bubbleWidget],
      ),
    );
  }
}
