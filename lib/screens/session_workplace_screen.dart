import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_state_repository.dart';

class SessionWorkplaceScreen  extends StatefulWidget {
  final UserProfile userProfile;
  final String therapyType;
  final Therapist? therapist;
  final PeerGroup? peerGroup;
  final String sessionFormat;
  final AppStateRepository repository;
  final VoidCallback onEndSession;

  const SessionWorkplaceScreen ({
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
  State<SessionWorkplaceScreen> createState() => _SessionWorkplaceScreenState();

}
class _SessionWorkplaceScreenState extends State<SessionWorkplaceScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _showSafetyMenu = false;
  bool _isMuted = false;
  bool _isVideoOff = false;
  bool _sendAsCounterpart = false; // Allows interactive two-way testing

String get _couunterpartName =>
    widget.therapist?.pseudonym??
  widget.peerGroup?.name??
  'Support Member';

@override
  void diispose() {
  _messageController.dispose();
  _scrollController.dispose();
  super.dispose();
}

void _sendMessage() {,
  final text = _messageController.text.trim();
  if(text.isEmpty) return;

  final isUserMessage = !_sendAsCounterpart;
  widget.repository.sendMessage(
  _roomId,
  ChatMessage(
    id: DateTime.now().millisecondsSinceEpoch.toString(),
    senderName: isUserMessage?
     widget.userProfile.pseudonym
     : _couunterpartName,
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
    if(_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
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
    builder: (ctx) =>
        StatefulBuilder(
          builder: (ctx, setDialogState) =>
              AlertDialog(
                title: Text('Rate Session with ${widget.therapist!.pseudonym}'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Your anonymous feedback updates this practitioner's live rating.",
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
                        foregroundColor: Colors.white
                    ),
                    child: const Text('Submit Rating'),
                  ),
                ],
              ),
        ),
  );
}
String _fomartTime(DateTime dt ) {
  final hour = dt.hour % 12 ==  0 ? 12 : dt.hour % 12;
  final min = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour < 12 ? 'PM' : 'AM';
  return '$hour:$min $period';
}

@override
  Widget build(BuildContext context) {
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
                  //Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12 ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
              child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: _finishAndExit,
                      icon: const Icon(Icons.arrow_back,
                      color: Color(0xFF475569)),
                      ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headerTitle,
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
                      decoration: BoxDecoration(
                        color: const Color(0xFF4F46E5),
                        shape: BoxShape.circle,
                      ),
                    ),
              const SizedBox(width: 6),
              Text(
              'Encrypted.${widget.sessionFormat.toUpperCase()}',
              style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF16A34A),
              ),
              ),
              ],
                  ),
                  ],
                ),
                ],
              ),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              )
              ),
              ),


                )
              ),
              ],
              )
        )
    ),
)
}
    })
  }
}
}