class ReviewEntity {
  final String id;
  final String shopId;
  final String userName;
  final String userAvatar;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final List<String> images;
  final bool isVerifiedPurchase;

  const ReviewEntity({
    required this.id,
    required this.shopId,
    required this.userName,
    this.userAvatar = '',
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.images = const [],
    this.isVerifiedPurchase = false,
  });
}
