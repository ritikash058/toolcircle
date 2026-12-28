class ToolItem {
  const ToolItem({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.maxBorrowDays,
    required this.neighborhood,
    required this.neighborhoodNormalized,
    required this.isAvailable,
    required this.createdAt,
    this.imageUrl,
    this.imagePath,
    this.ownerName,
    this.ownerContactNote,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final String condition;
  final int maxBorrowDays;
  final String neighborhood;
  final String neighborhoodNormalized;
  final bool isAvailable;
  final DateTime createdAt;
  final String? imageUrl;
  final String? imagePath;
  final String? ownerName;
  final String? ownerContactNote;

  factory ToolItem.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'] as Map<String, dynamic>?;
    return ToolItem(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      title: (json['title'] as String?) ?? 'Untitled Tool',
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'Other',
      condition: (json['condition'] as String?) ?? 'Good',
      maxBorrowDays: (json['max_borrow_days'] as num?)?.toInt() ?? 7,
      neighborhood: (json['neighborhood'] as String?) ?? '',
      neighborhoodNormalized: (json['neighborhood_normalized'] as String?) ?? '',
      isAvailable: (json['is_available'] as bool?) ?? true,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      imageUrl: json['image_url'] as String?,
      imagePath: json['image_path'] as String?,
      ownerName: owner?['full_name'] as String?,
      ownerContactNote: owner?['contact_note'] as String?,
    );
  }
}
