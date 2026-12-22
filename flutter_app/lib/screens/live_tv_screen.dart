import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../api.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/mini_player.dart';

/// Every video from the i Radio 99.9 channel, newest first, straight from
/// /api/youtube/videos. One video plays at a time by id (playlist embeds show
/// "Video unavailable" for this channel).
class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key, this.api, this.player});

  final ApiClient? api;
  final PlayerService? player;

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  List<Map<String, dynamic>> _videos = [];
  Map<String, dynamic>? _live;
  String? _currentId;
  bool _loading = true;
  String? _error;
  WebViewController? _web;
  late final ApiClient _api = widget.api ?? ApiClient();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _api.youtubeVideos(),
        _api.youtubeLive().catchError((_) => <String, dynamic>{}),
      ]);
      final videos = results[0] as List<Map<String, dynamic>>;
      final live = results[1] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _videos = videos;
        _live = live['live'] == true ? live : null;
        _loading = false;
        if (_currentId == null && videos.isNotEmpty) _currentId = videos.first['id'] as String?;
      });
      _buildWebView();
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Videos could not be loaded. Check the server address.';
      });
    }
  }

  void _buildWebView() {
    if (kIsWeb || _currentId == null) return;
    final url = 'https://www.youtube.com/embed/$_currentId?rel=0&playsinline=1';
    _web ??= WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF020617))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final target = request.url;
            if (target.startsWith('https://www.youtube.com/embed/') ||
                target.startsWith('https://www.youtube-nocookie.com/embed/') ||
                target.startsWith('about:')) {
              return NavigationDecision.navigate;
            }
            if (target.startsWith('http')) launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
            return NavigationDecision.prevent;
          },
        ),
      );
    _web!.loadRequest(Uri.parse(url));
  }

  void _play(String id) {
    setState(() => _currentId = id);
    if (kIsWeb) return;
    _buildWebView();
  }

  Widget _player() {
    if (kIsWeb) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: const Color(0xFF020617),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(20),
          child: FilledButton.icon(
            onPressed: () => launchUrl(
              Uri.parse('https://www.youtube.com/watch?v=$_currentId'),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Watch on YouTube'),
          ),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: _web == null
          ? Container(color: const Color(0xFF020617), alignment: Alignment.center, child: const CircularProgressIndicator())
          : WebViewWidget(controller: _web!),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('i Radio 99.9 videos')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _player(),
                  if (_live != null)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(14)),
                      child: const Text('We are live now — the newest stream is playing.', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_error!, style: const TextStyle(color: Brand.inkSoft)),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: Text('${_videos.length} videos · newest first',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Brand.inkSoft)),
                  ),
                  ..._videos.map((v) {
                    final id = v['id'] as String;
                    final active = id == _currentId;
                    return InkWell(
                      onTap: () => _play(id),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: active ? Brand.orange : Brand.line, width: active ? 2 : 1),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                (v['thumbnail'] as String?) ?? '',
                                width: 108,
                                height: 61,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(width: 108, height: 61, color: Brand.line),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (v['title'] as String?) ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    active ? 'Now playing' : ((v['duration'] as String?) ?? 'Watch'),
                                    style: TextStyle(fontSize: 12, color: active ? Brand.orange : Brand.inkSoft),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.play_circle_fill_rounded, color: Brand.orange, size: 28),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
      bottomNavigationBar: widget.player == null
          ? null
          : SafeArea(child: AnimatedBuilder(animation: widget.player!, builder: (_, __) => MiniPlayer(player: widget.player!))),
    );
  }
}
