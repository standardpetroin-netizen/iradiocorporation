import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/brand_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 34),
          decoration: const BoxDecoration(
            gradient: Brand.gradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ABOUT I RADIO CORPORATION',
                style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.3),
              ),
              const SizedBox(height: 10),
              const Text(
                'Empowering communities through the power of radio',
                style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800, height: 1.2),
              ),
              const SizedBox(height: 10),
              const Text(
                'Delivering meaningful information, education and entertainment to underserved and remote communities across the nation.',
                style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading(title: 'Who We Are', center: false),
              SizedBox(height: 12),
              Text(
                'I Radio Corporation is a leading provider of radio services, founded by Narhari Patil. Driven by a passion to bring information and entertainment to remote areas, we strive to deliver high-quality radio content to our listeners.',
                style: TextStyle(color: Brand.inkSoft, fontSize: 13.5, height: 1.55),
              ),
              SizedBox(height: 12),
              Text(
                'With a strong focus on serving communities that have historically lacked access to traditional media, we are committed to bridging the digital divide and empowering individuals through the power of radio.',
                style: TextStyle(color: Brand.inkSoft, fontSize: 13.5, height: 1.55),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: const [
              FeatureCard(
                icon: Icons.mic_rounded,
                title: 'Quality Broadcasting',
                body: '',
                gradient: true,
              ),
              FeatureCard(
                icon: Icons.public_rounded,
                title: 'Wide Reach',
                body: '',
                gradient: true,
              ),
              FeatureCard(
                icon: Icons.groups_rounded,
                title: 'Community Focused',
                body: '',
                gradient: true,
              ),
              FeatureCard(
                icon: Icons.volunteer_activism_rounded,
                title: 'Purpose Driven',
                body: '',
                gradient: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: const [
              Expanded(child: StatTile(value: '100+', label: 'Broadcast Programs')),
              SizedBox(width: 10),
              Expanded(child: StatTile(value: '50K+', label: 'Listeners Reached')),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: const [
              Expanded(child: StatTile(value: '24/7', label: 'Community Impact')),
              SizedBox(width: 10),
              Expanded(child: StatTile(value: '10+', label: 'Social Initiatives')),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: SectionHeading(title: 'What We Broadcast'),
        ),
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              FeatureCard(
                icon: Icons.music_note_rounded,
                title: 'Music',
                body: 'Educational, cultural, devotional and entertainment programs.',
              ),
              SizedBox(height: 12),
              FeatureCard(
                icon: Icons.article_rounded,
                title: 'Information',
                body: 'Community updates, awareness and public-interest broadcasts.',
              ),
              SizedBox(height: 12),
              FeatureCard(
                icon: Icons.forum_rounded,
                title: 'Talk Shows',
                body: 'Discussions, interviews and social impact conversations.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: Brand.gradient,
              borderRadius: BorderRadius.circular(26),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Our Mission',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                SizedBox(height: 8),
                Text(
                  'To make information, education and culture available to every listener, no matter how remote the village or how small the town.',
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                SizedBox(height: 18),
                Text('Our Vision',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                SizedBox(height: 8),
                Text(
                  'A nation where communication is a right, not a privilege, and where local voices are heard loud and clear.',
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
