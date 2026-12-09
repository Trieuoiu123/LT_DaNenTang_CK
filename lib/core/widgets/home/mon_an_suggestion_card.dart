import 'package:flutter/material.dart';
import '../../../feature/buyer/home/presentation/cubit/home_state.dart';
import '../dngo_image.dart';

/// Widget hiển thị card món ăn suggestion từ AI
class MonAnSuggestionCard extends StatelessWidget {
  final MonAnSuggestion monAn;
  final VoidCallback onTap;

  const MonAnSuggestionCard({
    super.key,
    required this.monAn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hình ảnh món ăn (hỗ trợ cả asset local và URL)
            DngoImage(
              imagePath: monAn.hinhAnh,
              width: 120,
              height: 80,
              fit: BoxFit.cover,
              fallbackAsset: 'assets/img/order_dish_image.png',
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            // Tên món ăn
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                monAn.tenMonAn,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1C1C1E),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
