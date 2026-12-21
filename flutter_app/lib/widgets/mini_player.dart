import 'package:flutter/material.dart';

import '../models.dart';
import '../screens/live_tv_screen.dart';
import '../services/player_service.dart';
import '../theme.dart';

/// Sticky bar that appears once a station is selected, matching the web player.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final channel = player.channel;
        if (channel == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Brand.ink,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(color: Color(0x66020617), blurRadius: 28, offset: Offset(0, 14)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: channel.logoUrl.isEmpty
                          ? Container(
                              decoration: const BoxDecoration(gradient: Brand.gradient),
                              alignment: Alignment.center,
                              child: Text(
                                channel.initials,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                              ),
                            )
                          : Image.network(
                              channel.logoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                decoration: const BoxDecoration(gradient: Brand.gradient),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          channel.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(color: Brand.green, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${genreLabel(channel.genre)} · Live',
                              style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 11.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => player.toggle(channel),
                    icon: Icon(
                      player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Brand.ink,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(46, 46),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Watch i Radio 99.9',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LiveTvScreen(player: player)),
                    ),
                    icon: const Icon(Icons.live_tv_rounded, color: Colors.white70, size: 20),
                  ),
                  IconButton(
                    onPressed: player.stop,
                    icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                  ),
                ],
              ),
              if (player.error != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    player.error!,
                    style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11.5),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
