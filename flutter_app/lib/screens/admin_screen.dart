import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/brand_widgets.dart';

/// Admin area: sign in, then manage channels and the contact inbox.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _email = TextEditingController(text: 'admin@iradiocorporation.com');
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  AdminUser? _user;
  bool _booting = true;
  bool _busy = false;
  String? _error;

  List<Channel> _channels = const [];
  List<ContactMessage> _messages = const [];
  Map<String, dynamic> _stats = const {};

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    await widget.api.loadToken();
    final user = await widget.api.me();
    if (!mounted) return;
    setState(() {
      _user = user;
      _booting = false;
    });
    if (user != null) _loadAll();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await widget.api.login(_email.text.trim(), _password.text);
      if (!mounted) return;
      setState(() => _user = user);
      _password.clear();
      await _loadAll();
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await widget.api.logout();
    if (!mounted) return;
    setState(() {
      _user = null;
      _channels = const [];
      _messages = const [];
      _stats = const {};
    });
  }

  Future<void> _loadAll() async {
    try {
      final results = await Future.wait([
        widget.api.adminChannels(),
        widget.api.messages(),
        widget.api.stats(),
      ]);
      if (!mounted) return;
      setState(() {
        _channels = results[0] as List<Channel>;
        _messages = results[1] as List<ContactMessage>;
        _stats = results[2] as Map<String, dynamic>;
      });
    } catch (err) {
      if (!mounted) return;
      if (err is ApiException && (err.statusCode == 401 || err.statusCode == 403)) {
        await _logout();
      } else {
        _snack(err.toString(), error: true);
      }
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFFDC2626) : Brand.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_booting) {
      return const Center(child: CircularProgressIndicator(color: Brand.orange));
    }
    return _user == null ? _loginView() : _dashboardView();
  }

  /* ------------------------------------------------------------------ login */
  Widget _loginView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
      children: [
        const Center(child: BrandLogo(size: 78, radius: 24)),
        const SizedBox(height: 22),
        const Text(
          'Admin sign in',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage channels and the contact inbox.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.inkSoft, fontSize: 13),
        ),
        const SizedBox(height: 26),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: (v) => (v == null || v.isEmpty) ? 'Password is required' : null,
                onFieldSubmitted: (_) => _login(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12.5)),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: GradientButton(
                  label: 'Login',
                  icon: Icons.lock_open_rounded,
                  busy: _busy,
                  expand: true,
                  onPressed: _login,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Seed credentials come from server/.env.example:\nadmin@iradiocorporation.com / iRadio@2026',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, fontSize: 11.5, height: 1.5),
        ),
      ],
    );
  }

  /* -------------------------------------------------------------- dashboard */
  Widget _dashboardView() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      color: Brand.orange,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
        children: [
          Row(
            children: [
              const Icon(Icons.dashboard_customize_rounded, color: Brand.orange),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Admin Dashboard',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text(
                      _user?.email ?? '',
                      style: const TextStyle(fontSize: 11.5, color: Brand.muted),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, size: 16),
                label: const Text('Sign out'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: StatTile(value: '${_stats['channels'] ?? _channels.length}', label: 'Channels')),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '${_stats['activeChannels'] ?? '-'}', label: 'Active')),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: StatTile(value: '${_stats['featuredChannels'] ?? '-'}', label: 'Featured')),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '${_stats['unreadMessages'] ?? '-'}', label: 'Unread messages')),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text('Radio channels',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              FilledButton.icon(
                onPressed: () => _openChannelEditor(null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add channel'),
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.orange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_channels.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No channels yet. Use “Add channel” to create the first one.',
                  style: TextStyle(color: Brand.inkSoft)),
            )
          else
            ..._channels.map(_channelTile),
          const SizedBox(height: 26),
          Text(
            'Contact inbox (${_messages.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (_messages.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('No messages yet. Submissions from the contact page appear here.',
                  style: TextStyle(color: Brand.inkSoft)),
            )
          else
            ..._messages.map(_messageTile),
        ],
      ),
    );
  }

  Widget _channelTile(Channel channel) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: Brand.gradient,
              borderRadius: BorderRadius.circular(13),
            ),
            alignment: Alignment.center,
            child: Text(
              channel.initials,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 3),
                Text(
                  '${genreLabel(channel.genre)} · ${channel.isActive ? 'Active' : 'Hidden'}${channel.isFeatured ? ' · Featured' : ''}',
                  style: const TextStyle(fontSize: 11.5, color: Brand.muted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _openChannelEditor(channel),
            icon: const Icon(Icons.edit_rounded, size: 18, color: Brand.inkSoft),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: () => _confirmDeleteChannel(channel),
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFB91C1C)),
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }

  Widget _messageTile(ContactMessage message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: message.read ? Colors.white : const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${message.name} · ${message.email}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              IconButton(
                onPressed: () async {
                  await widget.api.markMessage(message.id, !message.read);
                  await _loadAll();
                },
                icon: Icon(
                  message.read ? Icons.mark_email_unread_rounded : Icons.mark_email_read_rounded,
                  size: 18,
                  color: Brand.inkSoft,
                ),
              ),
              IconButton(
                onPressed: () async {
                  await widget.api.deleteMessage(message.id);
                  await _loadAll();
                  _snack('Message deleted');
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFB91C1C)),
              ),
            ],
          ),
          Text(message.message,
              style: const TextStyle(fontSize: 12.5, color: Brand.inkSoft, height: 1.45)),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteChannel(Channel channel) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete channel?'),
        content: Text('“${channel.name}” will be removed from the catalog. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB91C1C)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.deleteChannel(channel.id);
      await _loadAll();
      _snack('Channel deleted');
    } catch (err) {
      _snack(err.toString(), error: true);
    }
  }

  Future<void> _openChannelEditor(Channel? existing) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ChannelEditorSheet(api: widget.api, channel: existing),
    );
    if (result == true) await _loadAll();
  }
}

class _ChannelEditorSheet extends StatefulWidget {
  const _ChannelEditorSheet({required this.api, this.channel});

  final ApiClient api;
  final Channel? channel;

  @override
  State<_ChannelEditorSheet> createState() => _ChannelEditorSheetState();
}

class _ChannelEditorSheetState extends State<_ChannelEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _stream;
  late final TextEditingController _video;
  late final TextEditingController _logo;
  late final TextEditingController _description;
  late String _genre;
  late bool _active;
  late bool _featured;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final c = widget.channel;
    _name = TextEditingController(text: c?.name ?? '');
    _stream = TextEditingController(text: c?.streamUrl ?? '');
    _video = TextEditingController(text: c?.videoUrl ?? '');
    _logo = TextEditingController(text: c?.logoUrl ?? '');
    _description = TextEditingController(text: c?.description ?? '');
    _genre = (c?.genre.isNotEmpty ?? false) ? c!.genre : 'music';
    _active = c?.isActive ?? true;
    _featured = c?.isFeatured ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _stream.dispose();
    _video.dispose();
    _logo.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final payload = {
      'name': _name.text.trim(),
      'stream_url': _stream.text.trim(),
      'video_url': _video.text.trim(),
      'genre': _genre,
      'logo_url': _logo.text.trim(),
      'description': _description.text.trim(),
      'is_active': _active,
      'is_featured': _featured,
    };
    try {
      if (widget.channel == null) {
        await widget.api.createChannel(payload);
      } else {
        await widget.api.updateChannel(widget.channel!.id, payload);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString()), backgroundColor: const Color(0xFFDC2626)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.channel == null ? 'Add New Radio Channel' : 'Edit Radio Channel',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Radio name *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Radio name is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stream,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Audio stream URL *',
                  hintText: 'https://.../playlist.m3u8',
                ),
                validator: (v) {
                  final value = (v ?? '').trim();
                  if (value.isEmpty) return 'Audio stream URL is required';
                  if (!value.startsWith('http')) return 'Must start with http(s)://';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _video,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Video stream URL (optional)',
                  hintText: 'https://www.youtube.com/@channel/live',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _genre,
                decoration: const InputDecoration(labelText: 'Genre *'),
                items: genreLabels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (value) => setState(() => _genre = value ?? 'music'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _logo,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(labelText: 'Logo URL (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Short description'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                activeColor: Brand.orange,
                title: const Text('Active (visible in catalog)'),
                onChanged: (v) => setState(() => _active = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _featured,
                activeColor: Brand.orange,
                title: const Text('Featured on home page'),
                onChanged: (v) => setState(() => _featured = v),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GradientButton(
                      label: widget.channel == null ? 'Save Channel' : 'Update Channel',
                      busy: _busy,
                      expand: true,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
