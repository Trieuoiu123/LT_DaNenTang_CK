import '../../domain/entities/review_entity.dart';

class ReviewModel extends ReviewEntity {
  const ReviewModel({
    required super.id,
    required super.shopId,
    required super.userName,
    super.userAvatar,
    required super.rating,
    required super.comment,
    required super.createdAt,
    super.images,
    super.isVerifiedPurchase,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'] ?? json['ngay_danh_gia'];
    return ReviewModel(
      id: (json['id'] ?? json['ma_danh_gia'] ?? '').toString(),
      shopId: (json['shopId'] ?? json['ma_gian_hang'] ?? '').toString(),
      userName:
          (json['userName'] ?? json['ten_nguoi_dung'] ?? 'Người dùng').toString(),
      userAvatar: (json['userAvatar'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      comment: (json['comment'] ?? json['binh_luan'] ?? '').toString(),
      createdAt: rawCreatedAt is String
          ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now())
          : DateTime.now(),
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isVerifiedPurchase: json['isVerifiedPurchase'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shopId': shopId,
      'userName': userName,
      'userAvatar': userAvatar,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
      'images': images,
      'isVerifiedPurchase': isVerifiedPurchase,
    };
  }
}
