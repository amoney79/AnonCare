import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WebRtcCallService extends ChangeNotifier {
  final SupabaseClient _supabase;
  final String roomId;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  RealtimeChannel? _signalingChannel;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  bool isInCall = false;
  bool isVideoCall = false;
  bool isMuted = false;
  bool isCameraOff = false;
  String callStatus = 'Idle';

  WebRtcCallService(this._supabase, this.roomId);

  Future<void> initializeRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    _setupSignaling();
  }

  void _setupSignaling() {
    _signalingChannel = _supabase.channel('webrtc_room_$roomId');

    _signalingChannel!
        .onBroadcast(
      event: 'offer',
      callback: (payload) async {
        await _handleRemoteOffer(payload);
      },
    )
        .onBroadcast(
      event: 'answer',
      callback: (payload) async {
        await _handleRemoteAnswer(payload);
      },
    )
        .onBroadcast(
      event: 'ice',
      callback: (payload) async {
        await _handleRemoteIce(payload);
      },
    )
        .onBroadcast(
      event: 'hangup',
      callback: (_) async {
        await endCall(broadcastHangup: false);
      },
    )
        .subscribe();
  }

  Future<void> _createPeerConnection({required bool withVideo}) async {
    final config = {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
      ]
    };

    _peerConnection = await createPeerConnection(config);

    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': withVideo
          ? {
        'facingMode': 'user',
        'width': {'ideal': 640},
        'height': {'ideal': 480},
      }
          : false,
    });

    localRenderer.srcObject = _localStream;

    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
    }

    _peerConnection!.onTrack = (RTCTrackEvent event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams[0];
        callStatus = 'Connected';
        notifyListeners();
      }
    };

    _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
      _signalingChannel?.sendBroadcastMessage(
        event: 'ice',
        payload: {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      );
    };
  }

  Future<void> startCall({required bool video}) async {
    isVideoCall = video;
    isInCall = true;
    callStatus = video ? 'Starting Video Call...' : 'Starting Voice Call...';
    notifyListeners();

    await _createPeerConnection(withVideo: video);

    final offer = await _peerConnection!.createOffer();
    await _peerConnection!.setLocalDescription(offer);

    await _signalingChannel?.sendBroadcastMessage(
      event: 'offer',
      payload: {
        'sdp': offer.sdp,
        'type': offer.type,
        'video': video,
      },
    );
    callStatus = 'Ringing / Waiting for peer...';
    notifyListeners();
  }

  Future<void> _handleRemoteOffer(Map<String, dynamic> payload) async {
    final video = payload['video'] as bool? ?? false;
    isVideoCall = video;
    isInCall = true;
    callStatus = 'Connecting incoming call...';
    notifyListeners();

    await _createPeerConnection(withVideo: video);

    await _peerConnection!.setRemoteDescription(
      RTCSessionDescription(payload['sdp'], payload['type']),
    );

    final answer = await _peerConnection!.createAnswer();
    await _peerConnection!.setLocalDescription(answer);

    await _signalingChannel?.sendBroadcastMessage(
      event: 'answer',
      payload: {
        'sdp': answer.sdp,
        'type': answer.type,
      },
    );
    callStatus = 'Connected';
    notifyListeners();
  }

  Future<void> _handleRemoteAnswer(Map<String, dynamic> payload) async {
    if (_peerConnection == null) return;
    await _peerConnection!.setRemoteDescription(
      RTCSessionDescription(payload['sdp'], payload['type']),
    );
    callStatus = 'Connected';
    notifyListeners();
  }

  Future<void> _handleRemoteIce(Map<String, dynamic> payload) async {
    if (_peerConnection == null) return;
    await _peerConnection!.addCandidate(
      RTCIceCandidate(
        payload['candidate'],
        payload['sdpMid'],
        payload['sdpMLineIndex'],
      ),
    );
  }

  bool _isDisposed = false;

  void safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  void toggleMute() {
    isMuted = !isMuted;
    _localStream?.getAudioTracks().forEach((t) => t.enabled = !isMuted);
    safeNotifyListeners();
  }

  void toggleCamera() {
    isCameraOff = !isCameraOff;
    _localStream?.getVideoTracks().forEach((t) => t.enabled = !isCameraOff);
    safeNotifyListeners();
  }

  Future<void> endCall({bool broadcastHangup = true}) async {
    if (broadcastHangup) {
      try {
        await _signalingChannel?.sendBroadcastMessage(
          event: 'hangup',
          payload: {},
        );
      } catch (_) {}
    }
    _localStream?.getTracks().forEach((t) => t.stop());
    try {
      await _localStream?.dispose();
      await _peerConnection?.close();
    } catch (_) {}
    _localStream = null;
    _peerConnection = null;
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    isInCall = false;
    callStatus = 'Idle';
    safeNotifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    try {
      _localStream?.getTracks().forEach((t) => t.stop());
      _localStream?.dispose();
      _peerConnection?.close();
      localRenderer.dispose();
      remoteRenderer.dispose();
      _signalingChannel?.unsubscribe();
    } catch (_) {}
    super.dispose();
  }
}