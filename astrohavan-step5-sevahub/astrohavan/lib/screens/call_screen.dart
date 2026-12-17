import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../api.dart';
import '../l10n.dart';
import '../theme.dart';

/// Voice call for an accepted booking. No phone numbers are involved.
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.bookingId, required this.name});
  final int bookingId;
  final String name;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  WebSocket? _socket;
  RTCPeerConnection? _peer;
  MediaStream? _mic;
  Timer? _timer;
  final _early = <RTCIceCandidate>[];
  Future<void> _queue = Future.value();
  bool _hasRemote = false;
  bool _caller = false;
  bool _muted = false;
  bool _speaker = false;
  bool _closed = false;
  int _seconds = 0;
  String _status = 'connecting';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      _mic = await navigator.mediaDevices
          .getUserMedia({'audio': true, 'video': false});
    } catch (_) {
      _fail('micNeeded');
      return;
    }
    if (_closed) return _release();
    try {
      final url = '${apiUrl.replaceFirst('http', 'ws')}/ws';
      _socket = await WebSocket.connect(url)
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      _fail('network');
      return;
    }
    if (_closed) return _release();
    _socket!.listen(
      (raw) {
        // Messages are handled one at a time, in order.
        _queue = _queue.then((_) async {
          if (!_closed) await _handle(jsonDecode(raw as String));
        }).catchError((_) => _fail('callFailed'));
      },
      onDone: () {
        // The audio can continue without signaling once connected.
        if (_status != 'connected') _fail('network');
      },
      onError: (_) {},
    );
    _send({
      'type': 'join',
      'token': sessionToken,
      'bookingId': widget.bookingId,
    });
  }

  void _send(Map<String, Object?> message) {
    final socket = _socket;
    if (socket?.readyState == WebSocket.open) socket!.add(jsonEncode(message));
  }

  Future<void> _handle(dynamic message) async {
    switch (message['type']) {
      case 'joined':
        _caller = message['caller'] as bool;
        await _createPeer(message['iceServers'] as List,
            message['relayOnly'] as bool);
        _setStatus('waiting');
      case 'ready':
        if (_caller) {
          final offer = await _peer!.createOffer();
          await _peer!.setLocalDescription(offer);
          _send({'type': 'offer', 'sdp': offer.sdp});
        }
      case 'offer':
      case 'answer':
        await _peer!.setRemoteDescription(RTCSessionDescription(
            message['sdp'] as String, message['type'] as String));
        _hasRemote = true;
        for (final candidate in _early) {
          await _peer!.addCandidate(candidate);
        }
        _early.clear();
        if (message['type'] == 'offer') {
          final answer = await _peer!.createAnswer();
          await _peer!.setLocalDescription(answer);
          _send({'type': 'answer', 'sdp': answer.sdp});
        }
      case 'candidate':
        final candidate = RTCIceCandidate(message['candidate'] as String?,
            message['sdpMid'] as String?, message['sdpMLineIndex'] as int?);
        if (_hasRemote) {
          await _peer!.addCandidate(candidate);
        } else {
          _early.add(candidate);
        }
      case 'left':
        _fail('callEnded');
      case 'error':
        _fail(message['code'] as String);
    }
  }

  Future<void> _createPeer(List servers, bool relayOnly) async {
    final peer = await createPeerConnection({
      'iceServers': servers,
      'iceTransportPolicy': relayOnly ? 'relay' : 'all',
      'sdpSemantics': 'unified-plan',
    });
    _peer = peer;
    peer.onIceCandidate = (c) => _send({
          'type': 'candidate',
          'candidate': c.candidate,
          'sdpMid': c.sdpMid,
          'sdpMLineIndex': c.sdpMLineIndex,
        });
    peer.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _setStatus('connected');
        _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        _fail('callFailed');
      }
    };
    for (final track in _mic!.getAudioTracks()) {
      await peer.addTrack(track, _mic!);
    }
  }

  void _setStatus(String status) {
    if (mounted && !_closed) setState(() => _status = status);
  }

  void _fail(String status) {
    if (_closed) return;
    _closed = true;
    _release();
    if (mounted) setState(() => _status = status);
  }

  void _release() {
    _timer?.cancel();
    _socket?.close();
    for (final track in _mic?.getTracks() ?? <MediaStreamTrack>[]) {
      track.stop();
    }
    _mic?.dispose();
    _peer?.close();
    _socket = null;
    _mic = null;
    _peer = null;
  }

  @override
  void dispose() {
    _closed = true;
    _release();
    super.dispose();
  }

  Widget _round(IconData icon, String key, VoidCallback onTap,
      {bool active = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          iconSize: 32,
          style: IconButton.styleFrom(
            backgroundColor: key == 'endCall'
                ? kMaroon
                : (active ? kInk : Colors.white),
            foregroundColor:
                key == 'endCall' || active ? Colors.white : kInk,
          ),
          onPressed: onTap,
          icon: Icon(icon),
        ),
        Text(tr(context, key)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final time =
        '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: kSunGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const CircleAvatar(
                  radius: 60,
                  backgroundColor: kCream,
                  child: Icon(Icons.person, size: 64, color: kMaroon)),
              const SizedBox(height: 16),
              Text(widget.name,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              Text(tr(context, _status)),
              if (_seconds > 0)
                Text(time, style: const TextStyle(fontSize: 36)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _round(Icons.mic_off, 'mute', () {
                    setState(() => _muted = !_muted);
                    for (final t in _mic?.getAudioTracks() ?? <MediaStreamTrack>[]) {
                      t.enabled = !_muted;
                    }
                  }, active: _muted),
                  _round(Icons.call_end, 'endCall',
                      () => Navigator.pop(context)),
                  _round(Icons.volume_up, 'speaker', () {
                    setState(() => _speaker = !_speaker);
                    Helper.setSpeakerphoneOn(_speaker);
                  }, active: _speaker),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
