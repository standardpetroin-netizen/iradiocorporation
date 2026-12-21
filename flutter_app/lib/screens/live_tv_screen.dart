import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/brand_widgets.dart';
import '../widgets/mini_player.dart';

/// Live video from the i Radio 99.9 YouTube channel.
///
/// The channel is the station's video: this screen plays its live stream, and
/// the same stream is what the web player shows behind every radio station.
class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key, this.player});

  final PlayerService? player;

  static const channelId = 'UCKkEbFWz52FVJZuJpU1l2OQ';
  static const channelUrl = 'https://www.youtube.com/@iradio99.9';

  static String embedUrl({bool uploads = false, bool autoplay = true}) {
    if (uploads) {
      // UU... is the uploads playlist that belongs to the UC... channel.
      return 'https://www.youtube.com/embed/videoseries?list=UU${channelId.substring(2)}'
          '&rel=0&autoplay=${autoplay ? 1 : 0}';
    }
    return 'https://www.youtube.com/embed/live_stream?channel=$channelId'
        '&rel=0&autoplay=${autoplay ? 1 : 0}';
  }

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  WebViewController? _controller;
  bool _uploads = false;
  bool _loading = true;
  String? _webviewError;

  bool get _supportsWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (_supportsWebView) _createController();
  }

  void _createController() {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF020617))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _loading = false;
                _webviewError = error.description;
              });
            }
          },
          onNavigationRequest: (request) {
            final url = request.url;
            if (url.startsWith('https://www.youtube.com/embed/') ||
                url.startsWith('https://www.youtube-nocookie.com/embed/') ||
                url.startsWith('about:') ||
                url.startsWith('data:')) {
              return NavigationDecision.navigate;
            }
            if (url.startsWith('http')) launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
            return NavigationDecision.prevent;
          },
        ),
      );

    if (defaultTargetPlatform == TargetPlatform.android) {
      // let the live stream start without an extra tap
      controller.setMediaPlaybackRequiresUserGesture(false);
    }

    controller.loadRequest(Uri.parse(LiveTvScreen.embedUrl(uploads: _uploads)));
    setState(() {
      _controller = controller;
      _loading = true;
      _webviewError = null;
    });
  }

  void _switchTab(bool uploads) {
    setState(() => _uploads = uploads);
    if (_supportsWebView) {
      _createController();
    }
  }

  Future<void> _openOnYouTube() async {
    await launchUrl(Uri.parse(LiveTvScreen.channelUrl), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.live_tv_rounded, color: Brand.orange, size: 20),
            SizedBox(width: 8),
            Text('Live TV · i Radio 99.9', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open on YouTube',
            onPressed: _openOnYouTube,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: Brand.gradient,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'LIVE VIDEO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Watch i Radio 99.9',
                        style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'The studio video channel streams live alongside the radio catalog.',
                        style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _TabButton(
                      label: 'Live stream',
                      selected: !_uploads,
                      onTap: () => _switchTab(false),
                    ),
                    const SizedBox(width: 8),
                    _TabButton(
                      label: 'Latest uploads',
                      selected: _uploads,
                      onTap: () => _switchTab(true),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _videoArea(),
                const SizedBox(height: 12),
                const Text(
                  'When the channel is not broadcasting, YouTube shows the stream as offline. '
                  'Switch to Latest uploads to watch the newest videos, or open the channel on YouTube.',
                  style: TextStyle(color: Brand.muted, fontSize: 11.5, height: 1.5),
                ),
                const SizedBox(height: 18),
                GradientButton(
                  label: 'Open channel on YouTube',
                  icon: Icons.open_in_new_rounded,
                  onPressed: _openOnYouTube,
                ),
              ],
            ),
          ),
          if (widget.player != null)
            AnimatedBuilder(
              animation: widget.player!,
              builder: (context, _) => MiniPlayer(player: widget.player!),
            ),
        ],
      ),
    );
  }

  Widget _videoArea() {
    final frame = AspectRatio(
      aspectRatio: 16 / 9,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF020617),
          borderRadius: BorderRadius.circular(22),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_supportsWebView && _controller != null)
                WebViewWidget(controller: _controller!)
              else
                _fallback(),
              if (_loading && _supportsWebView)
                const ColoredBox(
                  color: Color(0xFF020617),
                  child: Center(child: CircularProgressIndicator(color: Brand.orange)),
                ),
              if (_webviewError != null)
                ColoredBox(
                  color: const Color(0xCC020617),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'The video could not load here.',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _openOnYouTube,
                            child: const Text('Watch on YouTube'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return frame;
  }

  Widget _fallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.3),
          radius: 1.1,
          colors: [Color(0x99F97316), Color(0x80EC4899), Color(0xFF020617)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 64),
            const SizedBox(height: 10),
            const Text(
              'Watch i Radio 99.9',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 4),
            const Text(
              'Opens the live stream in your browser',
              style: TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _openOnYouTube,
              child: const Text('Play on YouTube', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? Brand.gradient : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? Colors.transparent : Brand.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            color: selected ? Colors.white : Brand.inkSoft,
          ),
        ),
      ),
    );
  }
}
