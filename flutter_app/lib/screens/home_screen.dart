import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/brand_widgets.dart';
import '../widgets/station_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.api,
    required this.player,
    required this.onBrowse,
    required this.onWatch,
  });

  final ApiClient api;
  final PlayerService player;
  final VoidCallback onBrowse;
  final VoidCallback onWatch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Channel> _featured = const [];
  bool _loading = true;
  String? _error;

  @override
  String _tagline =
      'Empowering communities through meaningful communication, education, and accessible radio services across the nation.';

  @override
  void initState() {
    super.initState();
    _loadSite();
    _load();
  }

  Future<void> _loadSite() async {
    try {
      final site = await widget.api.site();
      final tagline = site['heroSubtitle'] as String?;
      if (!mounted) return;
      if (tagline != null && tagline.trim().isNotEmpty) {
        setState(() => _tagline = tagline);
      }
    } catch (_) {
      // keep the default copy when the API is unreachable
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final featured = await widget.api.featured();
      final list = featured.isNotEmpty ? featured : (await widget.api.channels()).take(3).toList();
      if (!mounted) return;
      setState(() {
        _featured = list.take(3).toList();
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      color: Brand.orange,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _hero(context),
          const SizedBox(height: 26),
          const Row(
            children: [
              Expanded(child: StatTile(value: '100+', label: 'Programs Broadcasted')),
              SizedBox(width: 10),
              Expanded(child: StatTile(value: '50K+', label: 'Listeners Impacted')),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(child: StatTile(value: '24/7', label: 'Availability')),
              SizedBox(width: 10),
              Expanded(child: StatTile(value: '10+', label: 'Social Initiatives')),
            ],
          ),
          const SizedBox(height: 34),
          const SectionHeading(
            title: 'Live Right Now',
            subtitle: 'Featured stations from the iRadio catalog. Tap play and the stream starts instantly.',
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator(color: Brand.orange)),
            )
          else if (_error != null)
            _errorBox()
          else if (_featured.isEmpty)
            const Text('No stations on air yet. Add the first one from the admin panel.')
          else
            ..._featured.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: StationCard(channel: c, player: widget.player),
              ),
            ),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: widget.onBrowse,
              icon: const Icon(Icons.grid_view_rounded, size: 18),
              label: const Text('Browse all stations'),
            ),
          ),
          const SizedBox(height: 26),
          _liveTvCard(),
          const SizedBox(height: 26),
          _messageBanner(),
          const SizedBox(height: 34),
          const SectionHeading(
            title: 'Who We Are',
            subtitle:
                'I Radio Corporation, founded by Narhari Patil, is committed to bringing information, education and entertainment to communities that have limited access to traditional media.',
          ),
          const SizedBox(height: 18),
          const FeatureCard(
            icon: Icons.mic_rounded,
            title: 'High Quality Broadcasting',
            body: 'Clear, reliable and meaningful radio programs for listeners across all communities.',
          ),
          const SizedBox(height: 12),
          const FeatureCard(
            icon: Icons.public_rounded,
            title: 'Nationwide Reach',
            body: 'Connecting rural and urban communities through accessible communication.',
          ),
          const SizedBox(height: 12),
          const FeatureCard(
            icon: Icons.schedule_rounded,
            title: 'Always Accessible',
            body: 'Our platform is available anytime, anywhere for easy listening.',
          ),
          const SizedBox(height: 34),
          const SectionHeading(title: 'What We Offer'),
          const SizedBox(height: 18),
          const FeatureCard(
            icon: Icons.groups_rounded,
            title: 'Community Programs',
            body: 'Educational, awareness and social development programs.',
            gradient: true,
          ),
          const SizedBox(height: 12),
          const FeatureCard(
            icon: Icons.campaign_rounded,
            title: 'Public Voice Platform',
            body: 'Giving people a platform to share ideas and concerns.',
            gradient: true,
          ),
          const SizedBox(height: 12),
          const FeatureCard(
            icon: Icons.volunteer_activism_rounded,
            title: 'Social Impact',
            body: 'Dedicated to empowering underserved communities.',
            gradient: true,
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 26),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF7ED), Colors.white, Color(0xFFFDF2F8)],
        ),
        border: Border.all(color: Brand.orangeSoft),
      ),
      child: Column(
        children: [
          const BrandLogo(size: 92, radius: 26),
          const SizedBox(height: 18),
          RichText(
            textAlign: TextAlign.center,
            text: const TextSpan(
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15, color: Brand.ink),
              children: [
                TextSpan(text: 'iRadio '),
                TextSpan(
                  text: 'Corporation',
                  style: TextStyle(color: Brand.orange),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _tagline,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Brand.inkSoft, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              GradientButton(
                label: 'Start Listening',
                icon: Icons.play_arrow_rounded,
                onPressed: widget.onBrowse,
              ),
              OutlinedButton.icon(
                onPressed: widget.onWatch,
                icon: const Icon(Icons.live_tv_rounded, size: 18),
                label: const Text('Watch Live TV'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _liveTvCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: Brand.gradient,
        boxShadow: [
          BoxShadow(
            color: Brand.pink.withOpacity(0.28),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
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
          const SizedBox(height: 12),
          const Text(
            'Watch i Radio 99.9 on video',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Our studio video channel, streaming live while you listen to any station.',
            style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: widget.onWatch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow_rounded, color: Brand.orange, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Play live video',
                    style: TextStyle(color: Brand.ink, fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF020617)],
        ),
      ),
      child: const Column(
        children: [
          Text(
            'Our Message to Society',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 8),
          Text(
            'Small actions today create a powerful nation tomorrow',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
          SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _SloganPill(label: '🌱 Save Tree', color: Brand.green),
              _SloganPill(label: '⚡ Save Energy', color: Color(0xFFFACC15)),
              _SloganPill(label: '🇮🇳 Save Power of Nation', color: Brand.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _errorBox() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFECDD3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Stations are unavailable', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(_error!, style: const TextStyle(fontSize: 12.5, color: Brand.inkSoft)),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _load, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _SloganPill extends StatelessWidget {
  const _SloganPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    );
  }
}
