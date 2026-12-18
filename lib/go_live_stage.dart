import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'live_room_controller.dart';
import 'live_session_screen.dart';

class GoLiveStageScreen extends StatefulWidget {
  const GoLiveStageScreen({
    super.key,
    this.followerCount = 0,
  });

  final int followerCount;

  @override
  State<GoLiveStageScreen> createState() => _GoLiveStageScreenState();
}

class _GoLiveStageScreenState extends State<GoLiveStageScreen> {
  static const String _ownerEmail = 'sadheartmy@gmail.com';
  static const List<int> _ownerThresholds = <int>[0, 100, 500, 1000];

  final _titleController = TextEditingController(text: 'NB Tok LIVE');
  final _roomController = NbLiveRoomController();

  int _minFollowers = 1000;
  bool _ageConfirmed = false;
  bool _rulesAccepted = false;
  bool _starting = false;

  bool get _isOwner {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    return email.trim().toLowerCase() == _ownerEmail;
  }

  bool get _meetsFollowers =>
      _isOwner || widget.followerCount >= _minFollowers;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _startLive() async {
    if (_starting) return;
    if (!_meetsFollowers) {
      _showMessage('At least $_minFollowers followers required to go LIVE.');
      return;
    }
    if (!_ageConfirmed || !_rulesAccepted) {
      _showMessage('Please confirm 18+ age and accept LIVE safety rules.');
      return;
    }

    setState(() => _starting = true);
    try {
      final room = await _roomController.createOrStartRoom(
        title: _titleController.text,
      );
      final roomId = room['id']?.toString() ?? '';
      if (roomId.isEmpty) {
        throw StateError('LIVE room ID missing from server response.');
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => NbLiveSessionScreen(
            roomId: roomId,
            isHost: true,
            creatorUserId: _roomController.currentUserId,
            roomTitle: _titleController.text.trim(),
          ),
        ),
      );
    } catch (e) {
      if (mounted) _showMessage('Could not start LIVE: $e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Go LIVE'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'LIVE Title',
              labelStyle: TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white24),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.redAccent),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Followers: ${widget.followerCount} / Required: $_minFollowers',
            style: TextStyle(
              color: _meetsFollowers ? Colors.greenAccent : Colors.amberAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_isOwner) ...[
            const SizedBox(height: 10),
            const Text(
              'Owner Follower Requirement Toggle',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _ownerThresholds.map((value) {
                return ChoiceChip(
                  label: Text('$value'),
                  selected: _minFollowers == value,
                  onSelected: (_) => setState(() => _minFollowers = value),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _ageConfirmed,
            onChanged: (v) => setState(() => _ageConfirmed = v ?? false),
            title: const Text(
              'I confirm I am 18+ years old',
              style: TextStyle(color: Colors.white),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          CheckboxListTile(
            value: _rulesAccepted,
            onChanged: (v) => setState(() => _rulesAccepted = v ?? false),
            title: const Text(
              'I agree to follow NB Tok LIVE safety rules',
              style: TextStyle(color: Colors.white),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _starting ? null : _startLive,
            icon: const Icon(Icons.podcasts),
            label: Text(_starting ? 'Starting LIVE...' : 'Start LIVE'),
          ),
        ],
      ),
    );
  }
}
