import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../api.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/mini_player.dart';

/// Shows the i Radio 99.9 YouTube channel inside the app.
///
/// The channel's uploads playlist is embedded, so every video the channel
/// publishes appears here automatically. When the channel is live the screen
/// offers the live broadcast instead.
class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key, this.player, this.api});

  final PlayerService? player;
  final ApiClient? api;

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  final ApiClient _api = ApiClient();

  WebViewController? _web;
  String? _channelUrl;
  String? _uploadsEmbed;
  String? _liveEmbed;
  bool _live = false;
  bool _loading = true;
  bool _showLive = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final site = await _api.site();
      final yt = (site['youtube'] as Map?)?.cast<String, dynamic>() ?? const {};
      final uploads = yt['uploadsEmbed'] as String? ??
          'https://www.youtube.com/embed/videoseries?list=UUKkEbFWz52FVJZuJpU1l2OQ&rel=0';
      final live = yt['liveEmbed'] as String? ??
          'https://www.youtube.com/embed/live_stream?channel=UCKkEbFWz52FVJZuJpU1l2OQ&rel=0';
      final channelUrl = yt['channelUrl'] as String? ?? 'https://www.youtube.com/@iradio99.9';

      var isLive = false;
      try {
        final state = await _api.youtubeLive();
        isLive = state['live'] == true;
      } catch (_) {
        isLive = false;
      }

      if (!mounted) return;
      setState(() {
        _uploadsEmbed = uploads;
        _liveEmbed = live;
        _channelUrl = channelUrl;
        _live = isLive;
        _loading = false;
      });
      _mount(_showLive && isLive ? live : uploads);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the video channel. Check the API address.';
      });
    }
  }

  void _mount(String url) {
    if (kIsWeb) return;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF020617))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final target = request.url;
            if (target.startsWith('https://www.youtube.com/embed/') ||
                target.startsWith('about:') ||
                target.startsWith('https://accounts.google.com')) {
              return NavigationDecision.navigate;
            }
            if (target.startsWith('http')) {
              launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        controller.setMediaPlaybackRequiresUserGesture(false);
      } catch (_) {}
    }
    setState(() => _web = controller);
  }

  void _switchTo(bool live) {
    setState(() => _showLive = live);
    final url = live ? _liveEmbed : _uploadsEmbed;
    if (url != null) _mount(url);
  }

  Future<void> _openOnYouTube() async {
    final url = _channelUrl ?? 'https://www.youtube.com/@iradio99.9';
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live TV'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Row(
                    children: [
                      _Pill(
                        label: _live ? 'Live now' : 'Channel videos',
                        active: true,
                        onTap: () => _switchTo(false),
                      ),
                      const SizedBox(width: 8),
                      if (_live)
                        _Pill(
                          label: 'Watch live',
                          active: _showLive,
                          onTap: () => _switchTo(true),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        color: const Color(0xFF020617),
                        child: _loading
                            ? const Center(child: CircularProgressIndicator())
                            : _error != null
                                ? _ErrorBox(message: _error!, onRetry: _load)
                                : kIsWeb || _web == null
                                    ? _WebFallback(
                                        channelUrl: _channelUrl,
                                        onOpen: _openOnYouTube,
                                      )
                                    : WebViewWidget(controller: _web!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _showLive && _live
                        ? 'You are watching the live broadcast.'
                        : 'The playlist plays the newest videos from the channel and updates by itself when new videos are uploaded.',
                    style: const TextStyle(color: Brand.inkSoft, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _openOnYouTube,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open the channel on YouTube'),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: Brand.gradient,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Radio and video together',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Start any station in the catalog and keep this screen open to watch while you listen.',
                          style: TextStyle(color: Colors.white70, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.player != null) MiniPlayer(player: widget.player!),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Brand.orange : Colors.white,
          border: Border.all(color: active ? Brand.orange : Brand.line),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: active ? Colors.white : Brand.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white54, size: 36),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class _WebFallback extends StatelessWidget {
  const _WebFallback({required this.channelUrl, required this.onOpen});

  final String? channelUrl;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 56),
          const SizedBox(height: 10),
          const Text(
            'Open the channel to watch',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: onOpen, child: const Text('Watch on YouTube')),
        ],
      ),
    );
  }
}
