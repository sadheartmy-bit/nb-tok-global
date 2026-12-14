import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchScreen extends StatefulWidget {
  final bool onlyPeople;
  final bool onlySongs;
  const SearchScreen({super.key, this.onlyPeople = false, this.onlySongs = false});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _songCtrl = TextEditingController();
  final TextEditingController _peopleCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final _sb = Supabase.instance.client;
  final AudioPlayer _player = AudioPlayer();

  List<Map<String, dynamic>> _users = [];
  List<String> _followingUsers = ['@nbtok_official'];
  List<dynamic> _songs = [];
  List<Map<String, dynamic>> _favSongs = [];
  bool _loading = false, _loadingMore = false, _hasMore = true, _noNet = false, _playing = false;
  int _offset = 0, _token = 0;
  String _query = 'Trending Hits Funny Sound Effects', _tab = 'Songs';
  String? _playingUrl;
  Timer? _debounce;

  final List<Map<String, dynamic>> _defaultCreators = [
    {'username': 'nbtok_official', 'full_name': 'NB Tok Official'},
    {'username': 'nepal_lover', 'full_name': 'Nepal Lover'},
    {'username': 'dubai_vlog', 'full_name': 'Dubai Global Vlog'},
    {'username': 'kathmandu_star', 'full_name': 'Kathmandu Star'},
    {'username': 'pokhara_queen', 'full_name': 'Pokhara Queen'},
    {'username': 'everest_boy', 'full_name': 'Everest Adventure'},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.onlyPeople) _tab = 'Users';
    if (widget.onlySongs) _tab = 'Songs';
    _loadLocalPrefs();
    _loadDefault();
    _scrollCtrl.addListener(() {
      if (_tab == 'Songs' && !_loading && !_loadingMore && _hasMore && _scrollCtrl.hasClients &&
          _scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 250) {
        _loadMore();
      }
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() { _playing = false; _playingUrl = null; });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollCtrl.dispose();
    _player.dispose();
    _songCtrl.dispose();
    _peopleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('favorite_songs_v1');
    final flw = prefs.getStringList('following_list') ?? ['@nbtok_official'];
    if (mounted) {
      setState(() {
        _followingUsers = flw;
        if (raw != null && raw.isNotEmpty) {
          _favSongs = List<Map<String, dynamic>>.from(jsonDecode(raw));
        }
      });
    }
  }

  Future<void> _toggleFollowUser(String rawUsername) async {
    final handle = rawUsername.startsWith('@') ? rawUsername : '@$rawUsername';
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_followingUsers.contains(handle)) {
        _followingUsers.remove(handle);
      } else {
        _followingUsers.add(handle);
      }
    });
    await prefs.setStringList('following_list', _followingUsers);
  }

  Future<void> _toggleFav(dynamic song) async {
    final prefs = await SharedPreferences.getInstance();
    final map = Map<String, dynamic>.from(song);
    final id = map['trackId'] ?? map['trackName'];
    setState(() {
      if (_favSongs.any((s) => (s['trackId'] ?? s['trackName']) == id)) {
        _favSongs.removeWhere((s) => (s['trackId'] ?? s['trackName']) == id);
      } else {
        _favSongs.insert(0, map);
      }
    });
    await prefs.setString('favorite_songs_v1', jsonEncode(_favSongs));
  }

  bool _isFav(dynamic s) => _favSongs.any((x) => (x['trackId'] ?? x['trackName']) == (s['trackId'] ?? s['trackName']));

  Future<void> _togglePlay(dynamic song) async {
    final url = song['previewUrl']?.toString() ?? '';
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Audio preview not available')));
      return;
    }
    try {
      if (_playingUrl == url && _playing) {
        await _player.pause();
        if (mounted) setState(() => _playing = false);
      } else {
        await _player.stop();
        await _player.play(UrlSource(url));
        if (mounted) setState(() { _playingUrl = url; _playing = true; });
      }
    } on SocketException catch (_) {
      if (mounted) setState(() => _noNet = true);
    } catch (_) {}
  }

  Future<void> _loadDefault() async {
    setState(() { _loading = true; _noNet = false; });
    if (widget.onlyPeople) {
      await _searchUsers('');
    } else if (widget.onlySongs) {
      await _searchSongs('Trending Hits Funny Sound Effects', reset: true);
    } else {
      await Future.wait([_searchUsers(''), _searchSongs('Trending Hits Funny Sound Effects', reset: true)]);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _searchUsers(String q) async {
    try {
      final res = q.trim().isEmpty
          ? await _sb.from('profiles').select().limit(30)
          : await _sb.from('profiles').select().or('username.ilike.%$q%,full_name.ilike.%$q%').limit(40);
      final List<Map<String, dynamic>> fetched = List<Map<String, dynamic>>.from(res);
      final localMatches = q.trim().isEmpty
          ? _defaultCreators
          : _defaultCreators.where((c) =>
              c['username'].toString().toLowerCase().contains(q.toLowerCase()) ||
              c['full_name'].toString().toLowerCase().contains(q.toLowerCase())).toList();
      for (final item in localMatches) {
        if (!fetched.any((u) => u['username'] == item['username'])) {
          fetched.add(item);
        }
      }
      if (mounted) setState(() { _users = fetched; _noNet = false; });
    } on SocketException catch (_) {
      if (mounted) setState(() => _noNet = true);
    } catch (_) {
      if (mounted) setState(() => _users = _defaultCreators);
    }
  }

  Future<void> _searchSongs(String q, {bool reset = true}) async {
    final int tk = ++_token;
    final term = q.trim().isEmpty ? 'Trending Hits Funny Sound Effects' : q.trim();
    if (reset) { _query = term; _offset = 0; _hasMore = true; }
    final url = Uri.https(['itunes', 'apple', 'com'].join('.'), '/search', {
      'term': _query, 'media': 'music', 'entity': 'song', 'limit': '50', 'offset': '$_offset',
    });
    try {
      final res = await http.get(url).timeout(const Duration(seconds: 8));
      if (tk != _token) return;
      if (res.statusCode == 200) {
        final List<dynamic> list = json.decode(res.body)['results'] ?? [];
        if (mounted) {
          setState(() {
            _noNet = false;
            if (reset) {
              _songs = list;
            } else {
              final ids = _songs.map((e) => e['trackId']).toSet();
              _songs.addAll(list.where((e) => !ids.contains(e['trackId'])));
            }
            _offset += list.length;
            if (list.length < 20) _hasMore = false;
          });
        }
      }
    } on SocketException catch (_) {
      if (mounted && tk == _token) setState(() => _noNet = true);
    } on TimeoutException catch (_) {
      if (mounted && tk == _token) setState(() => _noNet = true);
    } catch (_) {}
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    await _searchSongs(_query, reset: false);
    if (mounted) setState(() => _loadingMore = false);
  }

  void _onChanged(String val, bool isPeople) {
    _debounce?.cancel();
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      isPeople ? await _searchUsers(val) : await _searchSongs(val, reset: true);
      if (mounted) setState(() => _loading = false);
    });
  }
  @override
  Widget build(BuildContext context) {
    final list = _tab == 'Favorites' ? _favSongs : _songs;
    final isPeople = widget.onlyPeople || _tab == 'Users';
    final tabsToShow = widget.onlyPeople
        ? ['Users']
        : (widget.onlySongs ? ['Songs', 'Favorites'] : ['Songs', 'Favorites', 'Users']);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        titleSpacing: 8,
        title: Container(
          height: 42,
          decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(25)),
          child: TextField(
            controller: isPeople ? _peopleCtrl : _songCtrl,
            onChanged: (v) => _onChanged(v, isPeople),
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: isPeople ? 'Search people by name or @username...' : 'Search songs, artists, or funny effects...',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
              prefixIcon: Icon(isPeople ? Icons.person_search : Icons.search, color: Colors.pinkAccent),
              suffixIcon: (isPeople ? _peopleCtrl.text : _songCtrl.text).isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
                      onPressed: () {
                        isPeople ? _peopleCtrl.clear() : _songCtrl.clear();
                        _onChanged('', isPeople);
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: Column(children: [
        if (tabsToShow.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: tabsToShow.map((t) {
              final act = _tab == t;
              final lbl = t == 'Songs' ? 'Sounds' : (t == 'Favorites' ? 'Favorites (${_favSongs.length})' : 'People');
              return InkWell(
                onTap: () => setState(() => _tab = t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: act ? Colors.pinkAccent : Colors.transparent, width: 2.5))),
                  child: Text(lbl, style: TextStyle(color: act ? Colors.white : Colors.grey, fontWeight: act ? FontWeight.bold : FontWeight.normal)),
                ),
              );
            }).toList(),
          ),
        const Divider(color: Colors.white12, height: 1),
        Expanded(
          child: _noNet
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off_rounded, color: Colors.redAccent, size: 54),
                      const SizedBox(height: 10),
                      const Text('No Internet Connection', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('Please check your network and try again', style: TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
                        onPressed: _loadDefault,
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const Text('Retry', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                )
              : _loading
                  ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                  : isPeople
                      ? (_users.isEmpty
                          ? const Center(child: Text('No people found', style: TextStyle(color: Colors.grey)))
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _users.length,
                              itemBuilder: (_, i) {
                                final u = _users[i];
                                final uname = u['username']?.toString() ?? 'user';
                                final handle = uname.startsWith('@') ? uname : '@$uname';
                                final isFlw = _followingUsers.contains(handle);
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.pinkAccent,
                                    backgroundImage: u['avatar_url'] != null ? NetworkImage(u['avatar_url']) : null,
                                    child: u['avatar_url'] == null ? const Icon(Icons.person, color: Colors.white) : null,
                                  ),
                                  title: Text(u['full_name'] ?? 'NB Tok Creator', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  subtitle: Text(handle, style: const TextStyle(color: Colors.grey)),
                                  trailing: handle == '@nbtok_official'
                                      ? null
                                      : ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isFlw ? Colors.white12 : Colors.pinkAccent,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                          ),
                                          onPressed: () => _toggleFollowUser(handle),
                                          child: Text(isFlw ? 'Following' : 'Follow', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                );
                              },
                            ))
                      : (list.isEmpty
                          ? const Center(child: Text('No sounds found', style: TextStyle(color: Colors.grey)))
                          : ListView.builder(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.all(12),
                              itemCount: list.length + (_loadingMore ? 1 : 0),
                              itemBuilder: (_, i) {
                                if (i >= list.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Center(child: CircularProgressIndicator(color: Colors.pinkAccent, strokeWidth: 2.5)),
                                  );
                                }
                                final s = list[i];
                                final play = _playingUrl == s['previewUrl'] && _playing;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => _togglePlay(s),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Row(
                                      children: [
                                        Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(8),
                                              child: Image.network(
                                                s['artworkUrl100'] ?? '',
                                                width: 52,
                                                height: 52,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => const Icon(Icons.music_note, color: Colors.white, size: 40),
                                              ),
                                            ),
                                            Container(
                                              width: 52,
                                              height: 52,
                                              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                                              child: Icon(
                                                play ? Icons.pause_circle_filled : Icons.play_circle_fill,
                                                color: play ? Colors.pinkAccent : Colors.white,
                                                size: 30,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                s['trackName'] ?? 'Unknown Sound',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: play ? Colors.pinkAccent : Colors.white,
                                                  fontWeight: play ? FontWeight.bold : FontWeight.w500,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                s['artistName'] ?? 'Sound Effect',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: Colors.grey, fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(_isFav(s) ? Icons.favorite : Icons.favorite_border, color: _isFav(s) ? Colors.pinkAccent : Colors.white70),
                                          onPressed: () => _toggleFav(s),
                                        ),
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            side: const BorderSide(color: Colors.pinkAccent),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          ),
                                          icon: const Icon(Icons.check_circle_outline, size: 15, color: Colors.pinkAccent),
                                          label: const Text('Use', style: TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold)),
                                          onPressed: () async {
                                            await _player.stop();
                                            if (context.mounted) Navigator.pop(context, s);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            )),
        ),
      ]),
    );
  }
}

