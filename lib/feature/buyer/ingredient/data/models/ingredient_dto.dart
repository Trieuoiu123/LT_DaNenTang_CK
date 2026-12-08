import '../../../../../core/models/danh_muc_nguyen_lieu_model.dart';
import '../../../../../core/models/nguyen_lieu_detail_model.dart';
import '../../../../../core/models/nguyen_lieu_model.dart';
import '../../domain/entities/ingredient_entity.dart';

class CategoryDto extends CategoryEntity {
  const CategoryDto({
    required super.id,
    required super.name,
    super.imageUrl,
    super.ingredientCount,
  });

  factory CategoryDto.fromJson(Map<String, dynamic> json) {
    return CategoryDto(
      id: (json['ma_nhom_nguyen_lieu'] ?? json['id'] ?? '').toString(),
      name: (json['ten_nhom_nguyen_lieu'] ?? json['name'] ?? '').toString(),
      imageUrl: json['hinh_anh']?.toString(),
      ingredientCount: (json['so_nguyen_lieu'] as num?)?.toInt() ?? 0,
    );
  }

  factory CategoryDto.fromModel(DanhMucNguyenLieuModel model) {
    return CategoryDto(
      id: model.maNhomNguyenLieu,
      name: model.tenNhomNguyenLieu,
      ingredientCount: model.soNguyenLieu,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ma_nhom_nguyen_lieu': id,
      'ten_nhom_nguyen_lieu': name,
      'hinh_anh': imageUrl,
      'so_nguyen_lieu': ingredientCount,
    };
  }
}

class StallSellerDto extends StallSellerEntity {
  const StallSellerDto({
    required super.stallId,
    required super.stallName,
    required super.position,
    required super.originalPrice,
    required super.finalPrice,
    super.imageUrl,
    super.stockQuantity,
    super.unit,
    super.status,
  });

  factory StallSellerDto.fromJson(Map<String, dynamic> json) {
    return StallSellerDto(
      stallId: (json['ma_gian_hang'] ?? json['stallId'] ?? '').toString(),
      stallName: (json['ten_gian_hang'] ?? json['stallName'] ?? '').toString(),
      position: (json['vi_tri'] ?? json['position'] ?? '').toString(),
      originalPrice: _toDouble(json['gia_goc'] ?? json['originalPrice']) ?? 0,
      finalPrice: _toDouble(json['gia_cuoi'] ?? json['finalPrice']) ?? 0,
      imageUrl: (json['hinh_anh'] ?? json['imageUrl'])?.toString(),
      stockQuantity:
          (json['so_luong_ban'] ?? json['stockQuantity'] as num?)?.toInt() ?? 0,
      unit: (json['don_vi_ban'] ?? json['unit'])?.toString(),
      status: (json['tinh_trang'] ?? json['status'] ?? 'dang_mo_cua').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ma_gian_hang': stallId,
      'ten_gian_hang': stallName,
      'vi_tri': position,
      'gia_goc': originalPrice,
      'gia_cuoi': finalPrice,
      'hinh_anh': imageUrl,
      'so_luong_ban': stockQuantity,
      'don_vi_ban': unit,
      'tinh_trang': status,
    };
  }
}

class IngredientDto extends IngredientEntity {
  const IngredientDto({
    required super.id,
    required super.name,
    required super.categoryId,
    required super.categoryName,
    super.unit,
    super.imageUrl,
    super.originalPrice,
    super.finalPrice,
    super.stallCount,
    super.sellers,
  });

  factory IngredientDto.fromJson(Map<String, dynamic> json) {
    final rawSellers = json['sellers'];
    final sellers = rawSellers is List
        ? rawSellers
            .whereType<Map>()
            .map((e) => StallSellerDto.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <StallSellerEntity>[];

    return IngredientDto(
      id: (json['ma_nguyen_lieu'] ?? json['id'] ?? '').toString(),
      name: (json['ten_nguyen_lieu'] ?? json['name'] ?? '').toString(),
      categoryId:
          (json['ma_nhom_nguyen_lieu'] ?? json['categoryId'] ?? '').toString(),
      categoryName: (json['ten_nhom_nguyen_lieu'] ?? json['categoryName'] ?? '')
          .toString(),
      unit: (json['don_vi'] ?? json['unit'])?.toString(),
      imageUrl: (json['hinh_anh'] ?? json['imageUrl'])?.toString(),
      originalPrice: _toDouble(json['gia_goc'] ?? json['originalPrice']),
      finalPrice: _toDouble(json['gia_cuoi'] ?? json['finalPrice']),
      stallCount: (json['so_gian_hang'] ?? json['stallCount'] as num?)?.toInt() ??
          sellers.length,
      sellers: sellers,
    );
  }

  factory IngredientDto.fromModel(NguyenLieuModel model) {
    return IngredientDto(
      id: model.maNguyenLieu,
      name: model.tenNguyenLieu,
      categoryId: model.maNhomNguyenLieu,
      categoryName: model.tenNhomNguyenLieu,
      unit: model.donVi,
      imageUrl: model.hinhAnh,
      originalPrice: model.giaGoc,
      finalPrice: double.tryParse(model.giaCuoi ?? ''),
      stallCount: model.soGianHang,
    );
  }

  factory IngredientDto.fromDetailResponse(NguyenLieuDetailResponse res) {
    return IngredientDto(
      id: res.data.maNguyenLieu,
      name: res.data.tenNguyenLieu,
      categoryId: res.data.maNhomNguyenLieu,
      categoryName: res.data.tenNhomNguyenLieu,
      unit: res.data.donVi,
      imageUrl: res.data.hinhAnh,
      originalPrice: res.data.giaGoc,
      finalPrice: double.tryParse(res.data.giaCuoi ?? ''),
      stallCount: res.data.soGianHang,
      sellers: res.sellers.data
          .map((s) => StallSellerDto(
                stallId: s.maGianHang,
                stallName: s.tenGianHang,
                position: s.viTri,
                originalPrice: s.giaGoc ?? 0,
                finalPrice: double.tryParse(s.giaCuoi ?? '') ?? (s.giaGoc ?? 0),
                imageUrl: s.hinhAnh,
                stockQuantity: s.soLuongBan,
                unit: s.donViBan,
                status: s.tinhTrang,
              ))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ma_nguyen_lieu': id,
      'ten_nguyen_lieu': name,
      'ma_nhom_nguyen_lieu': categoryId,
      'ten_nhom_nguyen_lieu': categoryName,
      'don_vi': unit,
      'hinh_anh': imageUrl,
      'gia_goc': originalPrice,
      'gia_cuoi': finalPrice,
      'so_gian_hang': stallCount,
      'sellers': sellers
          .map((s) => StallSellerDto(
                stallId: s.stallId,
                stallName: s.stallName,
                position: s.position,
                originalPrice: s.originalPrice,
                finalPrice: s.finalPrice,
                imageUrl: s.imageUrl,
                stockQuantity: s.stockQuantity,
                unit: s.unit,
                status: s.status,
              ).toJson())
          .toList(),
    };
  }
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
