class Order {
  final int id;
  final int userId;
  final int photoId;
  final String status;
  final String? createdAt;
  
  // Optional: Details from join if needed, but per requirements we just list purchase
  // But wait, the backend endpoint GET /users/:id/orders returns joined data (photo_id, title, etc.)
  // So we need a standard Order model, or maybe a "MyOrder" model that includes photo details.
  // Let's create a combined one for simplicity.
  final String? photoTitle;
  final String? photoPreviewUrl;
  final String? originalUrl;
  final double? price;

  Order({
    required this.id,
    required this.userId,
    required this.photoId,
    required this.status,
    this.createdAt,
    this.photoTitle,
    this.photoPreviewUrl,
    this.originalUrl,
    this.price,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      userId: json['user_id'] ?? 0, // Backend might not return user_id in the joined list, or it might be 'user_id' in orders table
      photoId: json['photo_id'],
      status: json['status'],
      createdAt: json['created_at'],
      photoTitle: json['title'],
      photoPreviewUrl: json['preview_url'],
      originalUrl: json['original_url'],
      price: json['price'] != null ? double.parse(json['price'].toString()) : null,
    );
  }
}
