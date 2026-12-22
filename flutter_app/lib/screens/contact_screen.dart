import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/brand_widgets.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  String _contactEmail = 'narharipatil1969@gmail.com';
  String _contactPhone = '+91 7709979585';

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadSite();
  }

  Future<void> _loadSite() async {
    try {
      final site = await widget.api.site();
      if (!mounted) return;
      setState(() {
        final email = site['email'] as String?;
        final phone = site['phone'] as String?;
        if (email != null && email.trim().isNotEmpty) _contactEmail = email;
        if (phone != null && phone.trim().isNotEmpty) _contactPhone = phone;
      });
    } catch (_) {
      // keep the defaults when the API is unreachable
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await widget.api.sendContact(
        name: _name.text.trim(),
        email: _email.text.trim(),
        message: _message.text.trim(),
      );
      if (!mounted) return;
      _name.clear();
      _email.clear();
      _message.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message sent successfully!'), backgroundColor: Brand.green),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString()), backgroundColor: const Color(0xFFDC2626)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      children: [
        const SectionHeading(
          title: 'Let’s build connection through communication',
          subtitle:
              'Reach out for collaborations, questions, partnerships, or support. We believe strong communication builds stronger communities.',
        ),
        const SizedBox(height: 22),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Name', hintText: 'Your name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Email', hintText: 'you@example.com'),
                validator: (v) {
                  final value = (v ?? '').trim();
                  if (value.isEmpty) return 'Email is required';
                  final ok = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
                  return ok ? null : 'Enter valid email';
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _message,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Message', hintText: 'Write your message here...'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Message is required' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: GradientButton(
                  label: 'Send Message',
                  icon: Icons.send_rounded,
                  busy: _sending,
                  expand: true,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: Brand.gradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('I Radio Corporation',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              SizedBox(height: 8),
              Text(
                'Dedicated to strengthening communication, empowering voices, and connecting communities through meaningful radio services.',
                style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _ContactTile(
          icon: Icons.mail_rounded,
          label: 'Email',
          value: _contactEmail,
          url: 'mailto:$_contactEmail',
        ),
        const SizedBox(height: 10),
        _ContactTile(
          icon: Icons.phone_rounded,
          label: 'Phone',
          value: _contactPhone,
          url: 'tel:${_contactPhone.replaceAll(RegExp(r'[^+0-9]'), '')}',
        ),
        const SizedBox(height: 10),
        const _ContactTile(
          icon: Icons.location_on_rounded,
          label: 'Address',
          value:
              'M/s I Radio Corporation\nShri Narhari Patil\n312, Madhali Galli\nPadal, Panhala\nKolhapur - 416205\nMaharashtra, India',
        ),
      ],
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.icon, required this.label, required this.value, this.url});

  final IconData icon;
  final String label;
  final String value;
  final String? url;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Brand.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Brand.orangeSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: Brand.orangeDark, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Brand.muted, letterSpacing: 0.6),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
