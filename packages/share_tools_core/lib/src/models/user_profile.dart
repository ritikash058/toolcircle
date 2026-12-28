class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.neighborhood,
    required this.neighborhoodNormalized,
    this.contactNote,
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String neighborhood;
  final String neighborhoodNormalized;
  final String? contactNote;
  final DateTime? createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?)?.trim().isNotEmpty == true
          ? json['full_name'] as String
          : 'Neighbor',
      neighborhood: (json['neighborhood'] as String?) ?? '',
      neighborhoodNormalized: (json['neighborhood_normalized'] as String?) ?? '',
      contactNote: json['contact_note'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'N';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? fullName,
    String? neighborhood,
    String? neighborhoodNormalized,
    String? contactNote,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      neighborhood: neighborhood ?? this.neighborhood,
      neighborhoodNormalized:
          neighborhoodNormalized ?? this.neighborhoodNormalized,
      contactNote: contactNote ?? this.contactNote,
      createdAt: createdAt,
    );
  }
}
