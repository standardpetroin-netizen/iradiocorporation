import 'package:flutter/material.dart';

import '../models.dart';
import '../services/player_service.dart';
import '../theme.dart';

class StationCard extends StatelessWidget {
  const StationCard({super.key, required this.channel, required this.player});

  final Channel channel;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final active = player.isCurrent(channel);
        final playing = active && player.isPlaying;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: active ? Brand.orange : Brand.line, width: active ? 1.6 : 1),
            boxShadow: const [
              BoxShadow(color: Color(0x0F0F172A), blurRadius: 20, offset: Offset(0, 10)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Logo(channel: channel),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          channel.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _Tag(label: genreLabel(channel.genre)),
                            const _Tag(label: '● Live', tone: _TagTone.green),
                            if (channel.videoUrl.isNotEmpty)
                              const _Tag(label: 'Video', tone: _TagTone.violet),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                channel.description.isEmpty
                    ? 'Live radio stream from iRadio Corporation.'
                    : channel.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Brand.inkSoft, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: Brand.gradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => player.toggle(channel),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              playing ? 'Playing' : (active ? 'Paused' : 'Listen Live'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.channel});

  final Channel channel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        gradient: Brand.gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: channel.logoUrl.isEmpty
          ? Text(
              channel.initials,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
            )
          : Image.network(
              channel.logoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Text(
                channel.initials,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
    );
  }
}

enum _TagTone { orange, green, violet }

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.tone = _TagTone.orange});

  final String label;
  final _TagTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      _TagTone.orange => (Brand.orangeSoft, Brand.orangeDark),
      _TagTone.green => (const Color(0xFFDCFCE7), const Color(0xFF15803D)),
      _TagTone.violet => (const Color(0xFFEDE9FE), const Color(0xFF6D28D9)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: colors.$1, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: colors.$2, letterSpacing: 0.4),
      ),
    );
  }
}
