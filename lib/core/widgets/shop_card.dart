import 'package:flutter/material.dart';
import 'dngo_image.dart';

/// Shop Card Widget
/// Hiển thị thông tin gian hàng dạng card nhỏ
class ShopCard extends StatelessWidget {
  final String shopId;
  final String shopName;
  final String? shopImage;
  final String? rating;
  final String? distance;
  final VoidCallback? onTap;

  const ShopCard({
    super.key,
    required this.shopId,
    required this.shopName,
    this.shopImage,
    this.rating,
    this.distance,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Shop Image
            DngoImage(
              imagePath: shopImage,
              width: double.infinity,
              height: 80,
              fit: BoxFit.cover,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              fallbackWidget: _buildPlaceholderImage(),
            ),
            
            // Shop Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Shop Name
                  Text(
                    shopName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: Color(0xFF1C1C1E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  
                  // Rating & Distance
                  Row(
                    children: [
                      if (rating != null) ...[
                        const Icon(
                          Icons.star,
                          size: 14,
                          color: Color(0xFFFFB800),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rating!,
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1C1C1E),
                          ),
                        ),
                      ],
                      if (rating != null && distance != null)
                        const Text(
                          ' • ',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF8E8E93),
                          ),
                        ),
                      if (distance != null)
                        Expanded(
                          child: Text(
                            distance!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF8E8E93),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF00B40F).withValues(alpha: 0.1),
            const Color(0xFF008EDB).withValues(alpha: 0.1),
          ],
        ),
      ),
      child: const Icon(
        Icons.store,
        size: 32,
        color: Color(0xFF00B40F),
      ),
    );
  }
}
