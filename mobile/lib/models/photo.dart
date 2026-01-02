class Photo {
  final int id;
  final String title;
  final double price;
  final String previewUrl;
  final String originalUrl;
  final int photographerId;
  final String photographerName;
  final bool isOwned;

  Photo({
    required this.id,
    required this.title,
    required this.price,
    required this.previewUrl,
    required this.originalUrl,
    required this.photographerId,
    this.photographerName = '',
    this.isOwned = false,
  });

  factory Photo.fromJson(Map<String, dynamic> json) {
    return Photo(
      id: json['id'],
      title: json['title'],
      // Handle price coming as int or double (Postgres numeric often comes strictly, but JSON usually handles it)
      // Safest way in Dart for money is usually just parsing to double
      price: double.parse(json['price'].toString()),
      previewUrl: json['preview_url'],
      originalUrl: json['original_url'],
      photographerId: json['photographer_id'],
      photographerName: json['photographer_name'] ?? 'Unknown',
      isOwned: json['is_owned'] ?? false,
    );
  }
}
