/// Data models shared by the Flutter client.
class Channel {
  final String id;
  final String name;
  final String streamUrl;
  final String videoUrl;
  final String genre;
  final String logoUrl;
  final String description;
  final bool isFeatured;
  final bool isActive;
  final DateTime? createdAt;

  Channel({
    required this.id,
    required this.name,
    required this.streamUrl,
    this.videoUrl = '',
    this.genre = 'music',
    this.logoUrl = '',
    this.description = '',
    this.isFeatured = false,
    this.isActive = true,
    this.createdAt,
  });

  factory Channel.fromJson(Map<String, dynamic> json) {
    return Channel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? 'Unknown station').toString(),
      streamUrl: (json['stream_url'] ?? '').toString(),
      videoUrl: (json['video_url'] ?? '').toString(),
      genre: (json['genre'] ?? '').toString(),
      logoUrl: (json['logo_url'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      isFeatured: json['is_featured'] == true,
      isActive: json['is_active'] != false,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }

  Map<String, dynamic> toPayload() => {
        'name': name,
        'stream_url': streamUrl,
        'video_url': videoUrl,
        'genre': genre,
        'logo_url': logoUrl,
        'description': description,
        'is_featured': isFeatured,
        'is_active': isActive,
      };

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'iR';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

class AdminUser {
  final String id;
  final String name;
  final String email;
  final String role;

  AdminUser({required this.id, required this.name, required this.email, required this.role});

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        role: (json['role'] ?? 'admin').toString(),
      );
}

class ContactMessage {
  final String id;
  final String name;
  final String email;
  final String message;
  final bool read;
  final DateTime? createdAt;

  ContactMessage({
    required this.id,
    required this.name,
    required this.email,
    required this.message,
    required this.read,
    this.createdAt,
  });

  factory ContactMessage.fromJson(Map<String, dynamic> json) => ContactMessage(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        message: (json['message'] ?? '').toString(),
        read: json['read'] == true,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      );
}

const Map<String, String> genreLabels = {
  'music': 'Music',
  'news': 'News',
  'talk_shows': 'Talk Shows',
  'sports': 'Sports',
  'jazz': 'Jazz',
  'rock': 'Rock',
  'classical': 'Classical',
  'electronic': 'Electronic',
};

String genreLabel(String value) {
  if (genreLabels.containsKey(value)) return genreLabels[value]!;
  if (value.isEmpty) return 'Radio';
  return value.replaceAll('_', ' ');
}
