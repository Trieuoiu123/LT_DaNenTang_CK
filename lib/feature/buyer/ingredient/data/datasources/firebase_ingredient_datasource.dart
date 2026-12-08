import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ingredient_dto.dart';

/// DataSource đọc/ghi danh mục và nguyên liệu từ Cloud Firestore.
class FirebaseIngredientDataSource {
  final FirebaseFirestore _firestore;

  FirebaseIngredientDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<CategoryDto>> getCategories({int limit = 20}) async {
    final snapshot = await _firestore.collection('categories').limit(limit).get();
    return snapshot.docs
        .map((doc) => CategoryDto.fromJson({'id': doc.id, ...doc.data()}))
        .toList();
  }

  Future<List<IngredientDto>> getIngredients({
    int limit = 20,
    String? categoryId,
  }) async {
    Query<Map<String, dynamic>> query = _firestore.collection('ingredients');
    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }
    final snapshot = await query.limit(limit).get();
    return snapshot.docs
        .map((doc) => IngredientDto.fromJson({'id': doc.id, ...doc.data()}))
        .toList();
  }

  Future<IngredientDto> getIngredientDetail(String ingredientId) async {
    final doc =
        await _firestore.collection('ingredients').doc(ingredientId).get();
    if (!doc.exists || doc.data() == null) {
      throw Exception('Không tìm thấy nguyên liệu $ingredientId trên Firestore');
    }
    return IngredientDto.fromJson({'id': doc.id, ...doc.data()!});
  }
}
