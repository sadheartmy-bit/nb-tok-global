import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'video_speed_engine.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _blockedUsers = [];
  bool _isLoadingBlocks = true;

  bool _isPrivateAccount = false;
  bool _allowComments = true;
  bool _allowDuet = true;
  bool _dataSaver = false;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndBlocks();
  }

  Future<void> _loadSettingsAndBlocks() async {
    setState(() => _isLoadingBlocks = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final localBlocked = prefs.getStringList('blocked_users') ?? [];
      final currentUser = _supabase.auth.currentUser;

      setState(() {
        _isPrivateAccount = prefs.getBool('pref_private_account') ?? false;
        _allowComments = prefs.getBool('pref_allow_comments') ?? true;
        _allowDuet = prefs.getBool('pref_allow_duet') ?? true;
        _dataSaver = prefs.getBool('pref_data_saver') ?? false;
      });

      List<Map<String, dynamic>> combinedList = [];
      if (currentUser != null) {
        try {
          final res = await _supabase
              .from('blocked_users')
              .select()
              .eq('blocker_id', currentUser.id);
          for (var row in res) {
            combinedList.add({
              'id': row['blocked_id']?.toString() ?? '',
              'username': row['blocked_username']?.toString() ?? 'User',
            });
          }
        } catch (_) {}
      }

      for (var item in localBlocked) {
        if (!combinedList.any((u) => u['id'] == item || u['username'] == item)) {
          combinedList.add({'id': item, 'username': item});
        }
      }

      if (mounted) {
        setState(() {
          _blockedUsers = combinedList;
          _isLoadingBlocks = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingBlocks = false);
    }
  }

  Future<void> _savePref(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _unblockUser(Map<String, dynamic> user) async {
    final targetId = user['id'].toString();
    final targetName = user['username'].toString();
    try {
      final prefs = await SharedPreferences.getInstance();
      final localBlocked = prefs.getStringList('blocked_users') ?? [];
      localBlocked.remove(targetId);
      localBlocked.remove(targetName);
      await prefs.setStringList('blocked_users', localBlocked);

      final currentUser = _supabase.auth.currentUser;
      if (currentUser != null) {
        try {
          await _supabase
              .from('blocked_users')
              .delete()
              .eq('blocker_id', currentUser.id)
              .eq('blocked_id', targetId);
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _blockedUsers.removeWhere((u) => u['id'] == targetId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unblocked @$targetName'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not unblock user. Please try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _openBlockedListSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161616),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Blocked Accounts',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  Expanded(
                    child: _isLoadingBlocks
                        ? const Center(child: TikTokProSpinner())
                        : _blockedUsers.isEmpty
                            ? const Center(
                                child: Text(
                                  'No blocked accounts',
                                  style: TextStyle(color: Colors.white54),
                                ),
                              )
                            : ListView.builder(
                                itemCount: _blockedUsers.length,
                                itemBuilder: (context, index) {
                                  final user = _blockedUsers[index];
                                  final name = user['username'] ?? 'User';
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.white12,
                                      child: Text(
                                        name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                        style: const TextStyle(color: Colors.white),
                                      ),
                                    ),
                                    title: Text('@$name', style: const TextStyle(color: Colors.white)),
                                    trailing: ElevatedButton(
                                      onPressed: () async {
                                        await _unblockUser(user);
                                        setModalState(() {});
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFFF0050),
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Unblock', style: TextStyle(fontSize: 12)),
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openFeedbackDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Report a problem / Feedback', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Describe your issue or suggestion...',
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF0050))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              try {
                await _supabase.from('feedback').insert({
                  'user_id': _supabase.auth.currentUser?.id ?? 'guest',
                  'message': text,
                });
              } catch (_) {}
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Thank you! Your feedback has been sent.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF0050)),
            child: const Text('Submit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final userEmail = user?.email ?? 'Guest Creator';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Settings and privacy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _sectionHeader('ACCOUNT & SECURITY'),
          ListTile(
            leading: const Icon(Icons.person_outline, color: Colors.white),
            title: const Text('Account information', style: TextStyle(color: Colors.white)),
            subtitle: Text(userEmail, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          ListTile(
            leading: const Icon(Icons.security_rounded, color: Color(0xFF00F2EA)),
            title: const Text('Security & Login status', style: TextStyle(color: Colors.white)),
            subtitle: Text(
              user != null ? 'Protected • Active session verified' : 'Guest mode • Sign in to secure account',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('PRIVACY'),
          SwitchListTile(
            secondary: const Icon(Icons.lock_outline, color: Colors.white),
            title: const Text('Private account', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Only approved followers can watch your videos', style: TextStyle(color: Colors.white54, fontSize: 12)),
            value: _isPrivateAccount,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _isPrivateAccount = val);
              _savePref('pref_private_account', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.comment_outlined, color: Colors.white),
            title: const Text('Allow comments', style: TextStyle(color: Colors.white)),
            value: _allowComments,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _allowComments = val);
              _savePref('pref_allow_comments', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.people_outline, color: Colors.white),
            title: const Text('Allow Duet', style: TextStyle(color: Colors.white)),
            value: _allowDuet,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _allowDuet = val);
              _savePref('pref_allow_duet', val);
            },
          ),
          ListTile(
            leading: const Icon(Icons.block_rounded, color: Colors.redAccent),
            title: const Text('Blocked accounts', style: TextStyle(color: Colors.white)),
            subtitle: Text('${_blockedUsers.length} blocked', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: () async {
              await _loadSettingsAndBlocks();
              _openBlockedListSheet();
            },
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('CONTENT & CACHE'),
          SwitchListTile(
            secondary: const Icon(Icons.data_saver_on_outlined, color: Colors.white),
            title: const Text('Data Saver', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Reduce mobile data usage when watching videos', style: TextStyle(color: Colors.white54, fontSize: 12)),
            value: _dataSaver,
            activeColor: const Color(0xFFFF0050),
            onChanged: (val) {
              setState(() => _dataSaver = val);
              _savePref('pref_data_saver', val);
            },
          ),
          ListTile(
            leading: const Icon(Icons.language, color: Colors.white),
            title: const Text('App language', style: TextStyle(color: Colors.white)),
            subtitle: const Text('English (Nepali coming soon)', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined, color: Colors.white),
            title: const Text('Free up space', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Clear preloaded video cache', style: TextStyle(color: Colors.white54, fontSize: 12)),
            onTap: () {
              FastVideoCache.disposeAll();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Video cache cleared successfully')),
              );
            },
          ),
          const Divider(color: Colors.white12),
          _sectionHeader('SUPPORT & ABOUT'),
          ListTile(
            leading: const Icon(Icons.feedback_outlined, color: Colors.white),
            title: const Text('Report a problem / Feedback', style: TextStyle(color: Colors.white)),
            trailing: const Icon(Icons.chevron_right, color: Colors.white38),
            onTap: _openFeedbackDialog,
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: Colors.white54),
            title: Text('NB Tok Global', style: TextStyle(color: Colors.white70, fontSize: 14)),
            subtitle: Text('Version 1.0.0 • Global Creator Edition', style: TextStyle(color: Colors.white38, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Text(
        title,
        style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8),
      ),
    );
  }
}
