class ChatAIResponse {
  final bool success;
  final String responseType; // 'text', 'menu_selection', 'suggestions', 'menu_detail'
  final String message;
  final ChatSuggestions? suggestions;
  final List<MenuSelection>? menus;
  final SelectedMenuDetail? selectedMenu;
  final String? hint;
  final String conversationId;

  ChatAIResponse({
    required this.success,
    this.responseType = 'text',
    required this.message,
    this.suggestions,
    this.menus,
    this.selectedMenu,
    this.hint,
    required this.conversationId,
  });

  factory ChatAIResponse.fromJson(Map<String, dynamic> json) {
    final rawSuggestions = json['suggestions'];
    final rawMenus = json['menus'];
    final rawSelectedMenu = json['selected_menu'];

    return ChatAIResponse(
      success: json['success'] == true,
      responseType: (json['response_type'] ?? 'text').toString(),
      message: (json['message'] ?? '').toString(),
      suggestions: rawSuggestions is Map
          ? ChatSuggestions.fromJson(Map<String, dynamic>.from(rawSuggestions))
          : null,
      menus: rawMenus is List
          ? rawMenus
              .whereType<Map>()
              .map((item) => MenuSelection.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : null,
      selectedMenu: rawSelectedMenu is Map
          ? SelectedMenuDetail.fromJson(Map<String, dynamic>.from(rawSelectedMenu))
          : null,
      hint: json['hint']?.toString(),
      conversationId: (json['conversation_id'] ?? '').toString(),
    );
  }
}

class ChatSuggestions {
  final List<MonAnSuggestion> monAn;
  final List<NguyenLieuSuggestion> nguyenLieu;

  ChatSuggestions({
    required this.monAn,
    required this.nguyenLieu,
  });

  factory ChatSuggestions.fromJson(Map<String, dynamic> json) {
    final rawMonAn = json['mon_an'];
    final rawNguyenLieu = json['nguyen_lieu'];
    return ChatSuggestions(
      monAn: rawMonAn is List
          ? rawMonAn
              .whereType<Map>()
              .map((item) => MonAnSuggestion.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : [],
      nguyenLieu: rawNguyenLieu is List
          ? rawNguyenLieu
              .whereType<Map>()
              .map((item) => NguyenLieuSuggestion.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : [],
    );
  }
}

class MonAnSuggestion {
  final String maMonAn;
  final String tenMonAn;
  final String hinhAnh;

  MonAnSuggestion({
    required this.maMonAn,
    required this.tenMonAn,
    required this.hinhAnh,
  });

  factory MonAnSuggestion.fromJson(Map<String, dynamic> json) {
    return MonAnSuggestion(
      maMonAn: (json['ma_mon_an'] ?? '').toString(),
      tenMonAn: (json['ten_mon_an'] ?? '').toString(),
      hinhAnh: (json['hinh_anh'] ?? '').toString(),
    );
  }
}

class NguyenLieuSuggestion {
  final String maNguyenLieu;
  final String tenNguyenLieu;
  final String? donVi;
  final String? dinhLuong;
  final String? hinhAnh;
  final GianHangSuggest? gianHangSuggest;
  final NguyenLieuActions actions;

  NguyenLieuSuggestion({
    required this.maNguyenLieu,
    required this.tenNguyenLieu,
    this.donVi,
    this.dinhLuong,
    this.hinhAnh,
    this.gianHangSuggest,
    required this.actions,
  });

  factory NguyenLieuSuggestion.fromJson(Map<String, dynamic> json) {
    final maNguyenLieu = (json['ma_nguyen_lieu'] ?? '').toString();
    final rawShop = json['gian_hang_suggest'];
    final shop = rawShop is Map
        ? GianHangSuggest.fromJson(Map<String, dynamic>.from(rawShop))
        : null;
    final rawActions = json['actions'];
    final actions = rawActions is Map
        ? NguyenLieuActions.fromJson(Map<String, dynamic>.from(rawActions))
        : NguyenLieuActions(
            canViewDetail: true,
            canAddToCart: shop != null,
            detailEndpoint: '/api/buyer/nguyen-lieu/$maNguyenLieu',
            addToCartEndpoint: shop != null ? '/api/buyer/cart/items' : null,
          );

    return NguyenLieuSuggestion(
      maNguyenLieu: maNguyenLieu,
      tenNguyenLieu: (json['ten_nguyen_lieu'] ?? '').toString(),
      donVi: json['don_vi']?.toString(),
      dinhLuong: json['dinh_luong']?.toString(),
      hinhAnh: json['hinh_anh']?.toString(),
      gianHangSuggest: shop,
      actions: actions,
    );
  }
}

class GianHangSuggest {
  final String maGianHang;
  final String tenGianHang;
  final String viTri;
  final String gia;
  final String donViBan;
  final double soLuong;

  GianHangSuggest({
    required this.maGianHang,
    required this.tenGianHang,
    required this.viTri,
    required this.gia,
    required this.donViBan,
    required this.soLuong,
  });

  factory GianHangSuggest.fromJson(Map<String, dynamic> json) {
    return GianHangSuggest(
      maGianHang: (json['ma_gian_hang'] ?? '').toString(),
      tenGianHang: (json['ten_gian_hang'] ?? '').toString(),
      viTri: (json['vi_tri'] ?? '').toString(),
      gia: (json['gia'] ?? '0').toString(),
      donViBan: (json['don_vi_ban'] ?? '').toString(),
      soLuong: _parseDouble(json['so_luong']),
    );
  }
}

class NguyenLieuActions {
  final bool canViewDetail;
  final bool canAddToCart;
  final String detailEndpoint;
  final String? addToCartEndpoint;

  NguyenLieuActions({
    required this.canViewDetail,
    required this.canAddToCart,
    required this.detailEndpoint,
    this.addToCartEndpoint,
  });

  factory NguyenLieuActions.fromJson(Map<String, dynamic> json) {
    return NguyenLieuActions(
      canViewDetail: json['can_view_detail'] != false,
      canAddToCart: json['can_add_to_cart'] == true,
      detailEndpoint: (json['detail_endpoint'] ?? '').toString(),
      addToCartEndpoint: json['add_to_cart_endpoint']?.toString(),
    );
  }
}

/// Model cho menu selection
class MenuSelection {
  final String menuId;
  final String tenMenu;
  final String moTa;
  final String phuHopVoi;
  final String icon;
  final List<MenuDish> monAn;

  MenuSelection({
    required this.menuId,
    required this.tenMenu,
    required this.moTa,
    required this.phuHopVoi,
    required this.icon,
    required this.monAn,
  });

  factory MenuSelection.fromJson(Map<String, dynamic> json) {
    final rawMonAn = json['mon_an'];
    return MenuSelection(
      menuId: (json['menu_id'] ?? '').toString(),
      tenMenu: (json['ten_menu'] ?? '').toString(),
      moTa: (json['mo_ta'] ?? '').toString(),
      phuHopVoi: (json['phu_hop_voi'] ?? '').toString(),
      icon: (json['icon'] ?? '').toString(),
      monAn: rawMonAn is List
          ? rawMonAn
              .whereType<Map>()
              .map((item) => MenuDish.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

/// Model cho món ăn trong menu
class MenuDish {
  final String maMonAn;
  final String tenMonAn;
  final String vaiTro;

  MenuDish({
    required this.maMonAn,
    required this.tenMonAn,
    required this.vaiTro,
  });

  factory MenuDish.fromJson(Map<String, dynamic> json) {
    return MenuDish(
      maMonAn: (json['ma_mon_an'] ?? '').toString(),
      tenMonAn: (json['ten_mon_an'] ?? '').toString(),
      vaiTro: (json['vai_tro'] ?? '').toString(),
    );
  }
}

/// Model cho menu detail (sau khi chọn menu)
class SelectedMenuDetail {
  final String menuId;
  final String tenMenu;
  final String moTa;
  final String phuHopVoi;
  final String icon;
  final List<MonAnDetail> monAn;

  SelectedMenuDetail({
    required this.menuId,
    required this.tenMenu,
    required this.moTa,
    required this.phuHopVoi,
    required this.icon,
    required this.monAn,
  });

  factory SelectedMenuDetail.fromJson(Map<String, dynamic> json) {
    final rawMonAn = json['mon_an'];
    return SelectedMenuDetail(
      menuId: (json['menu_id'] ?? '').toString(),
      tenMenu: (json['ten_menu'] ?? '').toString(),
      moTa: (json['mo_ta'] ?? '').toString(),
      phuHopVoi: (json['phu_hop_voi'] ?? '').toString(),
      icon: (json['icon'] ?? '').toString(),
      monAn: rawMonAn is List
          ? rawMonAn
              .whereType<Map>()
              .map((item) => MonAnDetail.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

/// Model cho món ăn chi tiết
class MonAnDetail {
  final String maMonAn;
  final String tenMonAn;
  final String hinhAnh;
  final int khoangThoiGian;
  final String doKho;
  final int khauPhanTieuChuan;
  final int calories;
  final List<NguyenLieuDetail> nguyenLieu;

  MonAnDetail({
    required this.maMonAn,
    required this.tenMonAn,
    required this.hinhAnh,
    required this.khoangThoiGian,
    required this.doKho,
    required this.khauPhanTieuChuan,
    required this.calories,
    required this.nguyenLieu,
  });

  factory MonAnDetail.fromJson(Map<String, dynamic> json) {
    final rawNl = json['nguyen_lieu'];
    return MonAnDetail(
      maMonAn: (json['ma_mon_an'] ?? '').toString(),
      tenMonAn: (json['ten_mon_an'] ?? '').toString(),
      hinhAnh: (json['hinh_anh'] ?? '').toString(),
      khoangThoiGian: _parseInt(json['khoang_thoi_gian']),
      doKho: (json['do_kho'] ?? '').toString(),
      khauPhanTieuChuan: _parseInt(json['khau_phan_tieu_chuan'], fallback: 2),
      calories: _parseInt(json['calories']),
      nguyenLieu: rawNl is List
          ? rawNl
              .whereType<Map>()
              .map((item) => NguyenLieuDetail.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

/// Model cho nguyên liệu chi tiết trong món ăn
class NguyenLieuDetail {
  final String maNguyenLieu;
  final String ten;
  final String? dinhLuong;
  final String? donVi;
  final List<GianHangDetail> gianHang;

  NguyenLieuDetail({
    required this.maNguyenLieu,
    required this.ten,
    this.dinhLuong,
    this.donVi,
    required this.gianHang,
  });

  factory NguyenLieuDetail.fromJson(Map<String, dynamic> json) {
    final rawGh = json['gian_hang'];
    return NguyenLieuDetail(
      maNguyenLieu: (json['ma_nguyen_lieu'] ?? '').toString(),
      ten: (json['ten'] ?? '').toString(),
      dinhLuong: json['dinh_luong']?.toString(),
      donVi: json['don_vi']?.toString(),
      gianHang: rawGh is List
          ? rawGh
              .whereType<Map>()
              .map((item) => GianHangDetail.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

/// Model cho gian hàng chi tiết
class GianHangDetail {
  final String maGianHang;
  final String tenGianHang;
  final String viTri;
  final String maCho;
  final String gia;
  final String donViBan;
  final double soLuong;

  GianHangDetail({
    required this.maGianHang,
    required this.tenGianHang,
    required this.viTri,
    required this.maCho,
    required this.gia,
    required this.donViBan,
    required this.soLuong,
  });

  factory GianHangDetail.fromJson(Map<String, dynamic> json) {
    return GianHangDetail(
      maGianHang: (json['ma_gian_hang'] ?? '').toString(),
      tenGianHang: (json['ten_gian_hang'] ?? '').toString(),
      viTri: (json['vi_tri'] ?? '').toString(),
      maCho: (json['ma_cho'] ?? '').toString(),
      gia: (json['gia'] ?? '0').toString(),
      donViBan: (json['don_vi_ban'] ?? '').toString(),
      soLuong: _parseDouble(json['so_luong']),
    );
  }
}

double _parseDouble(dynamic value, {double fallback = 0.0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? fallback;
  return fallback;
}
