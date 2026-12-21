import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/station_card.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.api, required this.player});

  final ApiClient api;
  final PlayerService player;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _search = TextEditingController();
  List<Channel> _all = const [];
  bool _loading = true;
  String? _error;
  String _genre = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.api.channels();
      if (!mounted) return;
      setState(() {
        _all = list;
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

  List<Channel> get _visible {
    final q = _search.text.trim().toLowerCase();
    var list = _all.where((c) => _genre == 'all' || c.genre == _genre);
    if (q.isNotEmpty) {
      list = list.where(
        (c) =>
            c.name.toLowerCase().contains(q) ||
            c.description.toLowerCase().contains(q) ||
            genreLabel(c.genre).toLowerCase().contains(q),
      );
    }
    final sorted = list.toList()
      ..sort((a, b) {
        final ad = a.createdAt ?? DateTime(2000);
        final bd = b.createdAt ?? DateTime(2000);
        return bd.compareTo(ad);
      });
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final genres = <String>{'all', ..._all.map((c) => c.genre)}.toList();
    final visible = _visible;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
          decoration: const BoxDecoration(
            gradient: Brand.gradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Live Radio Catalog',
                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.2),
              ),
              const SizedBox(height: 8),
              const Text(
                'Discover your sound universe',
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.2),
              ),
              const SizedBox(height: 8),
              const Text(
                'Explore featured radio stations, trending genres and live streams from around the world.',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search stations, genres...',
                  prefixIcon: const Icon(Icons.search_rounded, color: Brand.muted),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: genres.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final g = genres[i];
              final selected = g == _genre;
              return GestureDetector(
                onTap: () => setState(() => _genre = g),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: selected ? Brand.gradient : null,
                    color: selected ? null : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: selected ? Colors.transparent : Brand.line),
                  ),
                  child: Center(
                    child: Text(
                      g == 'all' ? 'All stations' : genreLabel(g),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: selected ? Colors.white : Brand.inkSoft,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: Brand.orange,
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Brand.orange))
                : _error != null
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          Text('Catalog unavailable\n$_error',
                              style: const TextStyle(color: Brand.inkSoft)),
                          const SizedBox(height: 12),
                          OutlinedButton(onPressed: _load, child: const Text('Try again')),
                        ],
                      )
                    : visible.isEmpty
                        ? ListView(
                            padding: const EdgeInsets.all(24),
                            children: const [
                              Text(
                                'No stations match your search',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Try a different keyword or pick another genre.',
                                style: TextStyle(color: Brand.inkSoft, fontSize: 13),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: visible.length + 1,
                            itemBuilder: (context, i) {
                              if (i == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10, left: 4),
                                  child: Text(
                                    '${visible.length} station${visible.length == 1 ? '' : 's'} found',
                                    style: const TextStyle(
                                      color: Brand.inkSoft,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              }
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: StationCard(channel: visible[i - 1], player: widget.player),
                              );
                            },
                          ),
          ),
        ),
      ],
    );
  }
}
