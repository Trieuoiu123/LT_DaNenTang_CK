const http = require('http');
const fs = require('fs');
const path = require('path');

function loadEnvFile() {
  const envPath = path.join(__dirname, '.env');
  if (!fs.existsSync(envPath)) return;
  const lines = fs.readFileSync(envPath, 'utf8').split(/\r?\n/);
  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eqIndex = line.indexOf('=');
    if (eqIndex <= 0) continue;
    const key = line.slice(0, eqIndex).trim();
    const val = line.slice(eqIndex + 1).trim().replace(/^["']|["']$/g, '');
    if (!(key in process.env)) {
      process.env[key] = val;
    }
  }
}

loadEnvFile();

const PORT = Number(process.env.PORT || 8000);

// ============================================================
// DATA MẪU
// ============================================================

const users = {
  nguoimua: {
    user_id: 'BUYER_001', ma_nguoi_dung: 'BUYER_001', sub: 'BUYER_001',
    buyer_id: 'BUYER_001', login_name: 'nguoimua', ten_dang_nhap: 'nguoimua',
    user_name: 'Nguyễn Văn Người Mua', ten_nguoi_dung: 'Nguyễn Văn Người Mua',
    role: 'nguoi_mua', vai_tro: 'nguoi_mua',
    phone: '0912345678', sdt: '0912345678',
    address: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM',
    dia_chi: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM',
    gender: 'M', gioi_tinh: 'M',
    ten_nguoi_dung_day_du: 'Nguyễn Văn Người Mua'
  },
  nguoiban: {
    user_id: 'SELLER_001', ma_nguoi_dung: 'SELLER_001', sub: 'SELLER_001',
    seller_id: 'SELLER_001', stall_id: 'GH01', ma_gian_hang: 'GH01',
    login_name: 'nguoiban', ten_dang_nhap: 'nguoiban',
    user_name: 'Trần Thị Người Bán', ten_nguoi_dung: 'Trần Thị Người Bán',
    role: 'nguoi_ban', vai_tro: 'nguoi_ban',
    phone: '0901234567', sdt: '0901234567',
    address: 'Kiot A12 - Chợ Bến Thành, Quận 1, TP.HCM',
    dia_chi: 'Kiot A12 - Chợ Bến Thành, Quận 1, TP.HCM',
    gender: 'F', gioi_tinh: 'F'
  },
  admin: {
    user_id: 'ADMIN_001', ma_nguoi_dung: 'ADMIN_001', sub: 'ADMIN_001',
    login_name: 'admin', ten_dang_nhap: 'admin',
    user_name: 'Ban Quản Lý Chợ Bến Thành', ten_nguoi_dung: 'Ban Quản Lý Chợ Bến Thành',
    role: 'quan_ly_cho', vai_tro: 'quan_ly_cho',
    phone: '0988888888', sdt: '0988888888',
    address: 'Văn phòng BQL Chợ Bến Thành, Quận 1, TP.HCM',
    dia_chi: 'Văn phòng BQL Chợ Bến Thành, Quận 1, TP.HCM',
    gender: 'M', gioi_tinh: 'M'
  }
};

const categories = [
  { ma_nhom_nguyen_lieu: 'CAT01', category_id: 'CAT01', ten_nhom_nguyen_lieu: 'Thịt & Trứng tươi', category_name: 'Thịt & Trứng tươi', hinh_anh: 'https://www.themealdb.com/images/ingredients/Beef.png', so_nguyen_lieu: 6 },
  { ma_nhom_nguyen_lieu: 'CAT02', category_id: 'CAT02', ten_nhom_nguyen_lieu: 'Rau củ quả', category_name: 'Rau củ quả', hinh_anh: 'https://www.themealdb.com/images/ingredients/Spinach.png', so_nguyen_lieu: 10 },
  { ma_nhom_nguyen_lieu: 'CAT03', category_id: 'CAT03', ten_nhom_nguyen_lieu: 'Hải sản tươi sống', category_name: 'Hải sản tươi sống', hinh_anh: 'https://www.themealdb.com/images/ingredients/Prawns.png', so_nguyen_lieu: 6 },
  { ma_nhom_nguyen_lieu: 'CAT04', category_id: 'CAT04', ten_nhom_nguyen_lieu: 'Trái cây tươi', category_name: 'Trái cây tươi', hinh_anh: 'https://www.themealdb.com/images/ingredients/Mango.png', so_nguyen_lieu: 5 },
  { ma_nhom_nguyen_lieu: 'CAT05', category_id: 'CAT05', ten_nhom_nguyen_lieu: 'Gia vị & Đồ khô', category_name: 'Gia vị & Đồ khô', hinh_anh: 'https://www.themealdb.com/images/ingredients/Fish%20Sauce.png', so_nguyen_lieu: 8 },
];

const ingredientCatalogSeed = [
  // CAT01 - Thịt & Trứng tươi (GH01)
  { ma: 'NL01', ten: 'Thịt ba chỉ bò Úc', donVi: 'Kg', maGianHang: 'GH01', maNhom: 'CAT01', tenNhom: 'Thịt & Trứng tươi', giaGoc: 220000, giaCuoi: 220000, soLuong: 50, img: 'https://www.themealdb.com/images/ingredients/Beef.png' },
  { ma: 'NL02', ten: 'Thịt heo ba rọi rút sườn', donVi: 'Kg', maGianHang: 'GH01', maNhom: 'CAT01', tenNhom: 'Thịt & Trứng tươi', giaGoc: 140000, giaCuoi: 133000, soLuong: 30, img: 'https://www.themealdb.com/images/ingredients/Pork.png' },
  { ma: 'NL09', ten: 'Ức gà phi lê tươi', donVi: 'Kg', maGianHang: 'GH01', maNhom: 'CAT01', tenNhom: 'Thịt & Trứng tươi', giaGoc: 85000, giaCuoi: 85000, soLuong: 40, img: 'https://www.themealdb.com/images/ingredients/Chicken%20Breast.png' },
  { ma: 'NL10', ten: 'Đùi gà góc tư tươi', donVi: 'Kg', maGianHang: 'GH01', maNhom: 'CAT01', tenNhom: 'Thịt & Trứng tươi', giaGoc: 75000, giaCuoi: 75000, soLuong: 35, img: 'https://www.themealdb.com/images/ingredients/Chicken%20Legs.png' },
  { ma: 'NL11', ten: 'Trứng gà ta sạch vỉ 10 quả', donVi: 'Vỉ', maGianHang: 'GH01', maNhom: 'CAT01', tenNhom: 'Thịt & Trứng tươi', giaGoc: 38000, giaCuoi: 38000, soLuong: 80, img: 'https://www.themealdb.com/images/ingredients/Eggs.png' },
  { ma: 'NL12', ten: 'Thịt vịt xiêm làm sẵn', donVi: 'Kg', maGianHang: 'GH01', maNhom: 'CAT01', tenNhom: 'Thịt & Trứng tươi', giaGoc: 115000, giaCuoi: 115000, soLuong: 20, img: 'https://www.themealdb.com/images/ingredients/Duck.png' },

  // CAT02 - Rau củ quả (GH02)
  { ma: 'NL03', ten: 'Rau xanh sạch theo mùa', donVi: 'Bó', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 18000, giaCuoi: 18000, soLuong: 100, img: 'https://www.themealdb.com/images/ingredients/Spinach.png' },
  { ma: 'NL04', ten: 'Cà chua bi Đà Lạt', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 35000, giaCuoi: 35000, soLuong: 60, img: 'https://www.themealdb.com/images/ingredients/Tomatoes.png' },
  { ma: 'NL13', ten: 'Cà rốt Đà Lạt tươi', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 28000, giaCuoi: 28000, soLuong: 70, img: 'https://www.themealdb.com/images/ingredients/Carrots.png' },
  { ma: 'NL14', ten: 'Khoai tây vàng Đà Lạt', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 32000, giaCuoi: 32000, soLuong: 65, img: 'https://www.themealdb.com/images/ingredients/Potatoes.png' },
  { ma: 'NL15', ten: 'Bông cải xanh Súp lơ', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 45000, giaCuoi: 45000, soLuong: 45, img: 'https://www.themealdb.com/images/ingredients/Broccoli.png' },
  { ma: 'NL16', ten: 'Hành tây củ tươi', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 26000, giaCuoi: 26000, soLuong: 80, img: 'https://www.themealdb.com/images/ingredients/Onion.png' },
  { ma: 'NL17', ten: 'Nấm rơm & nấm hương tươi', donVi: 'Hộp', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 65000, giaCuoi: 65000, soLuong: 40, img: 'https://www.themealdb.com/images/ingredients/Mushrooms.png' },
  { ma: 'NL18', ten: 'Dưa leo baby sạch', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 24000, giaCuoi: 24000, soLuong: 75, img: 'https://www.themealdb.com/images/ingredients/Cucumber.png' },
  { ma: 'NL19', ten: 'Bắp cải trắng Đà Lạt', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 22000, giaCuoi: 22000, soLuong: 90, img: 'https://www.themealdb.com/images/ingredients/Cabbage.png' },
  { ma: 'NL20', ten: 'Bí đỏ hồ lô tươi', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT02', tenNhom: 'Rau củ quả', giaGoc: 25000, giaCuoi: 25000, soLuong: 55, img: 'https://www.themealdb.com/images/ingredients/Pumpkin.png' },

  // CAT03 - Hải sản tươi sống (GH03)
  { ma: 'NL05', ten: 'Tôm sú sống tự nhiên', donVi: 'Kg', maGianHang: 'GH03', maNhom: 'CAT03', tenNhom: 'Hải sản tươi sống', giaGoc: 250000, giaCuoi: 237500, soLuong: 25, img: 'https://www.themealdb.com/images/ingredients/Prawns.png' },
  { ma: 'NL06', ten: 'Cá hồi Na Uy phi lê', donVi: 'Kg', maGianHang: 'GH03', maNhom: 'CAT03', tenNhom: 'Hải sản tươi sống', giaGoc: 380000, giaCuoi: 380000, soLuong: 15, img: 'https://www.themealdb.com/images/ingredients/Salmon.png' },
  { ma: 'NL21', ten: 'Mực ống tươi Phan Thiết', donVi: 'Kg', maGianHang: 'GH03', maNhom: 'CAT03', tenNhom: 'Hải sản tươi sống', giaGoc: 240000, giaCuoi: 240000, soLuong: 22, img: 'https://www.themealdb.com/images/ingredients/Squid.png' },
  { ma: 'NL22', ten: 'Cá thu tươi cắt khúc', donVi: 'Kg', maGianHang: 'GH03', maNhom: 'CAT03', tenNhom: 'Hải sản tươi sống', giaGoc: 210000, giaCuoi: 210000, soLuong: 30, img: 'https://www.themealdb.com/images/ingredients/Mackerel.png' },
  { ma: 'NL23', ten: 'Nghêu lụa sống sạch cát', donVi: 'Kg', maGianHang: 'GH03', maNhom: 'CAT03', tenNhom: 'Hải sản tươi sống', giaGoc: 65000, giaCuoi: 65000, soLuong: 45, img: 'https://www.themealdb.com/images/ingredients/Clams.png' },
  { ma: 'NL24', ten: 'Cá ngừ đại dương phi lê', donVi: 'Kg', maGianHang: 'GH03', maNhom: 'CAT03', tenNhom: 'Hải sản tươi sống', giaGoc: 195000, giaCuoi: 195000, soLuong: 20, img: 'https://www.themealdb.com/images/ingredients/Tuna.png' },

  // CAT04 - Trái cây tươi (GH02)
  { ma: 'NL07', ten: 'Xoài cát Hòa Lộc', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT04', tenNhom: 'Trái cây tươi', giaGoc: 80000, giaCuoi: 80000, soLuong: 40, img: 'https://www.themealdb.com/images/ingredients/Mango.png' },
  { ma: 'NL25', ten: 'Bơ sáp Đắk Lắk', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT04', tenNhom: 'Trái cây tươi', giaGoc: 65000, giaCuoi: 65000, soLuong: 35, img: 'https://www.themealdb.com/images/ingredients/Avocado.png' },
  { ma: 'NL26', ten: 'Cam sành Vĩnh Long', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT04', tenNhom: 'Trái cây tươi', giaGoc: 35000, giaCuoi: 35000, soLuong: 60, img: 'https://www.themealdb.com/images/ingredients/Orange.png' },
  { ma: 'NL27', ten: 'Chuối sứ chín cây', donVi: 'Nải', maGianHang: 'GH02', maNhom: 'CAT04', tenNhom: 'Trái cây tươi', giaGoc: 22000, giaCuoi: 22000, soLuong: 50, img: 'https://www.themealdb.com/images/ingredients/Banana.png' },
  { ma: 'NL28', ten: 'Táo giòn nhập khẩu', donVi: 'Kg', maGianHang: 'GH02', maNhom: 'CAT04', tenNhom: 'Trái cây tươi', giaGoc: 78000, giaCuoi: 78000, soLuong: 40, img: 'https://www.themealdb.com/images/ingredients/Apple.png' },

  // CAT05 - Gia vị & Đồ khô (GH01)
  { ma: 'NL08', ten: 'Nước mắm Phú Quốc 35 độ', donVi: 'Chai', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 45000, giaCuoi: 45000, soLuong: 60, img: 'https://www.themealdb.com/images/ingredients/Fish%20Sauce.png' },
  { ma: 'NL29', ten: 'Tỏi Lý Sơn nguyên củ', donVi: 'Gói', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 55000, giaCuoi: 55000, soLuong: 70, img: 'https://www.themealdb.com/images/ingredients/Garlic.png' },
  { ma: 'NL30', ten: 'Ớt hiểm đỏ tươi', donVi: 'Gói', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 15000, giaCuoi: 15000, soLuong: 90, img: 'https://www.themealdb.com/images/ingredients/Red%20Chilli.png' },
  { ma: 'NL31', ten: 'Gừng tươi nguyên củ', donVi: 'Gói', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 20000, giaCuoi: 20000, soLuong: 80, img: 'https://www.themealdb.com/images/ingredients/Ginger.png' },
  { ma: 'NL32', ten: 'Đậu hũ non tươi sạch', donVi: 'Hộp', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 12000, giaCuoi: 12000, soLuong: 100, img: 'https://www.themealdb.com/images/ingredients/Tofu.png' },
  { ma: 'NL33', ten: 'Sả cây tươi sạch', donVi: 'Bó', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 14000, giaCuoi: 14000, soLuong: 85, img: 'https://www.themealdb.com/images/ingredients/Lemongrass.png' },
  { ma: 'NL34', ten: 'Dầu hào đậm đặc', donVi: 'Chai', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 32000, giaCuoi: 32000, soLuong: 55, img: 'https://www.themealdb.com/images/ingredients/Oyster%20Sauce.png' },
  { ma: 'NL35', ten: 'Tiêu đen Phú Quốc nguyên hạt', donVi: 'Lọ', maGianHang: 'GH01', maNhom: 'CAT05', tenNhom: 'Gia vị & Đồ khô', giaGoc: 48000, giaCuoi: 48000, soLuong: 50, img: 'https://www.themealdb.com/images/ingredients/Black%20Pepper.png' },
];

const ingredients = ingredientCatalogSeed.map((item) => ({
  ma_nguyen_lieu: item.ma,
  id: item.ma,
  ten_nguyen_lieu: item.ten,
  don_vi: item.donVi,
  ma_gian_hang: item.maGianHang,
  stall_id: item.maGianHang,
  ma_nhom_nguyen_lieu: item.maNhom,
  ten_nhom_nguyen_lieu: item.tenNhom,
  category_id: item.maNhom,
  so_gian_hang: 1,
  gia_goc: item.giaGoc,
  gia_cuoi: String(item.giaCuoi),
  so_luong_ban: item.soLuong,
  ngay_cap_nhat: '2026-12-08',
  hinh_anh: item.img,
}));

const stalls = [
  {
    ma_gian_hang: 'GH01', id: 'GH01', ten_gian_hang: 'Sạp Thịt Cô Ba', vi_tri: 'Khu A - Số 12',
    so_dien_thoai: '0901234567', dia_chi: 'Kiot A12 - Chợ Bến Thành',
    danh_gia: 4.9, rating: 4.9, tinh_trang: 'dang_mo_cua',
    so_san_pham: 14, so_danh_gia: 128, ma_cho: 'C01',
    hinh_anh: 'https://images.unsplash.com/photo-1544025162-d76694265947?w=400',
    ngay_dang_ky: '2022-01-15',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' }
  },
  {
    ma_gian_hang: 'GH02', id: 'GH02', ten_gian_hang: 'Vựa Rau Sạch Chú Bảy', vi_tri: 'Khu B - Số 05',
    so_dien_thoai: '0902345678', dia_chi: 'Kiot B05 - Chợ Bến Thành',
    danh_gia: 4.8, rating: 4.8, tinh_trang: 'dang_mo_cua',
    so_san_pham: 15, so_danh_gia: 203, ma_cho: 'C01',
    hinh_anh: 'https://images.unsplash.com/photo-1488459716781-31db52582fe9?w=400',
    ngay_dang_ky: '2021-06-20',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' }
  },
  {
    ma_gian_hang: 'GH03', id: 'GH03', ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương', vi_tri: 'Khu C - Số 01',
    so_dien_thoai: '0903456789', dia_chi: 'Kiot C01 - Chợ Bến Thành',
    danh_gia: 5.0, rating: 5.0, tinh_trang: 'dang_mo_cua',
    so_san_pham: 6, so_danh_gia: 89, ma_cho: 'C01',
    hinh_anh: 'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?w=400',
    ngay_dang_ky: '2023-03-01',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' }
  }
];

const stallMap = Object.fromEntries(stalls.map((s) => [s.ma_gian_hang, s]));

// Tự động sinh danh sách nguyên liệu theo từng gian hàng từ 35 nguyên liệu
const stallIngredients = {};
for (const ing of ingredients) {
  if (!stallIngredients[ing.ma_gian_hang]) stallIngredients[ing.ma_gian_hang] = [];
  const pct = ing.gia_goc > 0 ? Math.round(((ing.gia_goc - Number(ing.gia_cuoi)) / ing.gia_goc) * 100) : 0;
  stallIngredients[ing.ma_gian_hang].push({
    ma_nguyen_lieu: ing.ma_nguyen_lieu,
    ten_nguyen_lieu: ing.ten_nguyen_lieu,
    don_vi: ing.don_vi,
    don_vi_ban: ing.don_vi,
    ma_nhom_nguyen_lieu: ing.ma_nhom_nguyen_lieu,
    ten_nhom_nguyen_lieu: ing.ten_nhom_nguyen_lieu,
    gia_goc: ing.gia_goc,
    gia_cuoi: Number(ing.gia_cuoi),
    so_luong_ban: ing.so_luong_ban,
    phan_tram_giam_gia: pct,
    ngay_cap_nhat: ing.ngay_cap_nhat,
    hinh_anh: ing.hinh_anh,
  });
}

// Tự động sinh gian hàng bán cho từng nguyên liệu (đầy đủ 35 nguyên liệu)
const ingredientSellers = {};
for (const ing of ingredients) {
  const st = stallMap[ing.ma_gian_hang] || stalls[0];
  ingredientSellers[ing.ma_nguyen_lieu] = [
    {
      ma_gian_hang: st.ma_gian_hang,
      ten_gian_hang: st.ten_gian_hang,
      vi_tri: st.vi_tri,
      ma_cho: st.ma_cho,
      gia_goc: ing.gia_goc,
      gia_cuoi: String(ing.gia_cuoi),
      hinh_anh: st.hinh_anh,
      ngay_cap_nhat: ing.ngay_cap_nhat,
      so_luong_ban: ing.so_luong_ban,
      don_vi_ban: ing.don_vi,
      tinh_trang: st.tinh_trang,
    },
  ];
}

const timeSlots = [
  { id: 'KG01', time_slot_id: 'KG01', name: '07:00 - 09:00 (Sáng sớm)' },
  { id: 'KG02', time_slot_id: 'KG02', name: '09:00 - 11:00 (Buổi sáng)' },
  { id: 'KG03', time_slot_id: 'KG03', name: '15:00 - 17:00 (Buổi chiều)' }
];

// In-memory cart
let cartItems = [];
let orderIdCounter = 1003;

const now = new Date();
const todayISO = now.toISOString();

const orders = [
  {
    order_id: 'DH001', ma_don_hang: 'DH001',
    tong_tien: 255000, total_price: 255000,
    tinh_trang_don_hang: 'chua_xac_nhan', order_status: 'chua_xac_nhan',
    ngay_tao: todayISO.replace('T', ' ').substring(0, 19),
    delivery_time: todayISO,
    thoi_gian_giao_hang: todayISO,
    delivery_address: JSON.stringify({ name: 'Nguyễn Văn Người Mua', phone: '0912345678', address: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM' }),
    dia_chi_giao_hang: JSON.stringify({ name: 'Nguyễn Văn Người Mua', phone: '0912345678', address: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM' }),
    nguoi_mua: { ma_nguoi_mua: 'BUYER_001', ten_nguoi_dung: 'Nguyễn Văn Người Mua', sdt: '0912345678' },
    thanh_toan: { hinh_thuc: 'tien_mat', hinh_thuc_text: 'Tiền mặt khi nhận hàng (COD)', da_thanh_toan: false },
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL01', ten_nguyen_lieu: 'Thịt ba chỉ bò Úc', so_luong: 1, don_gia: 220000, gia_cuoi: 220000, thanh_tien: 220000 },
      { ma_nguyen_lieu: 'NL04', ten_nguyen_lieu: 'Cà chua bi Đà Lạt', so_luong: 1, don_gia: 35000, gia_cuoi: 35000, thanh_tien: 35000 }
    ],
    chi_tiet_don_hang: [
      { ma_nguyen_lieu: 'NL01', ten_nguyen_lieu: 'Thịt ba chỉ bò Úc', so_luong: 1, don_gia: 220000, gia_cuoi: 220000, thanh_tien: 220000 },
      { ma_nguyen_lieu: 'NL04', ten_nguyen_lieu: 'Cà chua bi Đà Lạt', so_luong: 1, don_gia: 35000, gia_cuoi: 35000, thanh_tien: 35000 }
    ]
  },
  {
    order_id: 'DH002', ma_don_hang: 'DH002',
    tong_tien: 570000, total_price: 570000,
    tinh_trang_don_hang: 'dang_giao', order_status: 'dang_giao',
    ngay_tao: todayISO.replace('T', ' ').substring(0, 19),
    delivery_time: todayISO,
    thoi_gian_giao_hang: todayISO,
    delivery_address: JSON.stringify({ name: 'Trần Thị Khách Hàng', phone: '0988776655', address: '456 Đường Lê Lợi, Quận 1, TP.HCM' }),
    dia_chi_giao_hang: JSON.stringify({ name: 'Trần Thị Khách Hàng', phone: '0988776655', address: '456 Đường Lê Lợi, Quận 1, TP.HCM' }),
    nguoi_mua: { ma_nguoi_mua: 'BUYER_002', ten_nguoi_dung: 'Trần Thị Khách Hàng', sdt: '0988776655' },
    thanh_toan: { hinh_thuc: 'vnpay', hinh_thuc_text: 'Thanh toán VNPay', da_thanh_toan: true },
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL05', ten_nguyen_lieu: 'Tôm sú sống tự nhiên', so_luong: 2, don_gia: 250000, gia_cuoi: 250000, thanh_tien: 500000 },
      { ma_nguyen_lieu: 'NL03', ten_nguyen_lieu: 'Rau muống hạt sạch', so_luong: 2, don_gia: 15000, gia_cuoi: 15000, thanh_tien: 30000 },
      { ma_nguyen_lieu: 'NL08', ten_nguyen_lieu: 'Nước mắm Phú Quốc 35 độ', so_luong: 1, don_gia: 40000, gia_cuoi: 40000, thanh_tien: 40000 }
    ],
    chi_tiet_don_hang: [
      { ma_nguyen_lieu: 'NL05', ten_nguyen_lieu: 'Tôm sú sống tự nhiên', so_luong: 2, don_gia: 250000, gia_cuoi: 250000, thanh_tien: 500000 },
      { ma_nguyen_lieu: 'NL03', ten_nguyen_lieu: 'Rau muống hạt sạch', so_luong: 2, don_gia: 15000, gia_cuoi: 15000, thanh_tien: 30000 },
      { ma_nguyen_lieu: 'NL08', ten_nguyen_lieu: 'Nước mắm Phú Quốc 35 độ', so_luong: 1, don_gia: 40000, gia_cuoi: 40000, thanh_tien: 40000 }
    ]
  },
  {
    order_id: 'DH003', ma_don_hang: 'DH003',
    tong_tien: 380000, total_price: 380000,
    tinh_trang_don_hang: 'hoan_tat', order_status: 'hoan_tat',
    ngay_tao: '2026-10-23 10:00:00',
    delivery_time: '2026-10-23T11:30:00Z',
    thoi_gian_giao_hang: '2026-10-23T11:30:00Z',
    delivery_address: JSON.stringify({ name: 'Lê Văn Khách', phone: '0933221100', address: '789 Nguyễn Thị Minh Khai, Quận 3, TP.HCM' }),
    dia_chi_giao_hang: JSON.stringify({ name: 'Lê Văn Khách', phone: '0933221100', address: '789 Nguyễn Thị Minh Khai, Quận 3, TP.HCM' }),
    nguoi_mua: { ma_nguoi_mua: 'BUYER_003', ten_nguoi_dung: 'Lê Văn Khách', sdt: '0933221100' },
    thanh_toan: { hinh_thuc: 'tien_mat', hinh_thuc_text: 'Tiền mặt khi nhận hàng (COD)', da_thanh_toan: true },
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL06', ten_nguyen_lieu: 'Cá hồi Na Uy phi lê', so_luong: 1, don_gia: 380000, gia_cuoi: 380000, thanh_tien: 380000 }
    ],
    chi_tiet_don_hang: [
      { ma_nguyen_lieu: 'NL06', ten_nguyen_lieu: 'Cá hồi Na Uy phi lê', so_luong: 1, don_gia: 380000, gia_cuoi: 380000, thanh_tien: 380000 }
    ]
  }
];

// Mon an (dish) categories + dishes
const monAnCategories = [
  { ma_danh_muc_mon_an: 'DM01', ten_danh_muc_mon_an: 'Cơm', so_mon_an: 8, hinh_anh: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=300' },
  { ma_danh_muc_mon_an: 'DM02', ten_danh_muc_mon_an: 'Bún & Phở', so_mon_an: 12, hinh_anh: 'https://images.unsplash.com/photo-1569050467447-ce54b3bbc37d?w=300' },
  { ma_danh_muc_mon_an: 'DM03', ten_danh_muc_mon_an: 'Canh & Lẩu', so_mon_an: 6, hinh_anh: 'https://images.unsplash.com/photo-1585325701956-60dd9c8553bc?w=300' },
  { ma_danh_muc_mon_an: 'DM04', ten_danh_muc_mon_an: 'Xào & Chiên', so_mon_an: 9, hinh_anh: 'https://images.unsplash.com/photo-1496116218417-1a781b1c416c?w=300' },
  { ma_danh_muc_mon_an: 'DM05', ten_danh_muc_mon_an: 'Salad & Gỏi', so_mon_an: 5, hinh_anh: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=300' },
];

const monAnList = [
  {
    ma_mon_an: 'MA01', ten_mon_an: 'Cơm tấm sườn bì chả',
    hinh_anh: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=400',
    danh_muc: [{ ma_danh_muc_mon_an: 'DM01', ten_danh_muc_mon_an: 'Cơm' }],
    khoang_thoi_gian: 30, do_kho: 'Trung bình', khau_phan_tieu_chuan: 2, calories: 650,
    cach_thuc_hien: 'Ướp sườn 30 phút, nướng vàng. Luộc bì, trộn gỏi. Chiên chả trứng. Dọn với cơm tấm và đồ chua.',
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL01', ten_nguyen_lieu: 'Thịt ba chỉ bò Úc', so_luong: 200, don_vi: 'g', gia: 44000 },
      { ma_nguyen_lieu: 'NL04', ten_nguyen_lieu: 'Cà chua bi Đà Lạt', so_luong: 100, don_vi: 'g', gia: 3500 }
    ]
  },
  {
    ma_mon_an: 'MA02', ten_mon_an: 'Phở bò tái chín đặc biệt',
    hinh_anh: 'https://images.unsplash.com/photo-1569050467447-ce54b3bbc37d?w=400',
    danh_muc: [{ ma_danh_muc_mon_an: 'DM02', ten_danh_muc_mon_an: 'Bún & Phở' }],
    khoang_thoi_gian: 60, do_kho: 'Khó', khau_phan_tieu_chuan: 4, calories: 420,
    cach_thuc_hien: 'Hầm xương bò 6 tiếng với gia vị. Thái thịt mỏng. Trụng bánh phở. Chan nước dùng nóng.',
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL01', ten_nguyen_lieu: 'Thịt ba chỉ bò Úc', so_luong: 300, don_vi: 'g', gia: 66000 },
      { ma_nguyen_lieu: 'NL08', ten_nguyen_lieu: 'Nước mắm Phú Quốc 35 độ', so_luong: 30, don_vi: 'ml', gia: 1350 }
    ]
  },
  {
    ma_mon_an: 'MA03', ten_mon_an: 'Canh chua cá lóc',
    hinh_anh: 'https://images.unsplash.com/photo-1585325701956-60dd9c8553bc?w=400',
    danh_muc: [{ ma_danh_muc_mon_an: 'DM03', ten_danh_muc_mon_an: 'Canh & Lẩu' }],
    khoang_thoi_gian: 25, do_kho: 'Dễ', khau_phan_tieu_chuan: 3, calories: 280,
    cach_thuc_hien: 'Phi thơm tỏi, thêm cà chua xào mềm. Cho nước vào đun sôi, thêm cá, me, rau thơm. Nêm mắm muối.',
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL04', ten_nguyen_lieu: 'Cà chua bi Đà Lạt', so_luong: 200, don_vi: 'g', gia: 7000 },
      { ma_nguyen_lieu: 'NL03', ten_nguyen_lieu: 'Rau muống hạt sạch', so_luong: 150, don_vi: 'g', gia: 2250 }
    ]
  },
  {
    ma_mon_an: 'MA04', ten_mon_an: 'Tôm sú hấp sả',
    hinh_anh: 'https://images.unsplash.com/photo-1565680018434-b513d5e5fd47?w=400',
    danh_muc: [{ ma_danh_muc_mon_an: 'DM04', ten_danh_muc_mon_an: 'Xào & Chiên' }],
    khoang_thoi_gian: 15, do_kho: 'Dễ', khau_phan_tieu_chuan: 2, calories: 180,
    cach_thuc_hien: 'Rửa tôm sạch. Xếp sả dưới đáy nồi, để tôm lên. Hấp 8-10 phút. Ăn kèm muối tiêu chanh.',
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL05', ten_nguyen_lieu: 'Tôm sú sống tự nhiên', so_luong: 500, don_vi: 'g', gia: 125000 },
      { ma_nguyen_lieu: 'NL08', ten_nguyen_lieu: 'Nước mắm Phú Quốc 35 độ', so_luong: 20, don_vi: 'ml', gia: 900 }
    ]
  },
  {
    ma_mon_an: 'MA05', ten_mon_an: 'Cá hồi áp chảo sốt cam',
    hinh_anh: 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=400',
    danh_muc: [{ ma_danh_muc_mon_an: 'DM04', ten_danh_muc_mon_an: 'Xào & Chiên' }],
    khoang_thoi_gian: 20, do_kho: 'Trung bình', khau_phan_tieu_chuan: 2, calories: 350,
    cach_thuc_hien: 'Ướp cá hồi muối tiêu. Áp chảo 3-4 phút mỗi mặt. Làm sốt cam với bơ, nước cam, mật ong. Chan lên cá.',
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL06', ten_nguyen_lieu: 'Cá hồi Na Uy phi lê', so_luong: 300, don_vi: 'g', gia: 114000 },
      { ma_nguyen_lieu: 'NL07', ten_nguyen_lieu: 'Xoài cát Hòa Lộc', so_luong: 100, don_vi: 'g', gia: 8000 }
    ]
  },
  {
    ma_mon_an: 'MA06', ten_mon_an: 'Gỏi xoài tôm thịt',
    hinh_anh: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=400',
    danh_muc: [{ ma_danh_muc_mon_an: 'DM05', ten_danh_muc_mon_an: 'Salad & Gỏi' }],
    khoang_thoi_gian: 20, do_kho: 'Dễ', khau_phan_tieu_chuan: 4, calories: 220,
    cach_thuc_hien: 'Bào xoài xanh sợi mỏng. Luộc tôm và thịt heo. Trộn tất cả với nước mắm chua ngọt, tỏi ớt.',
    nguyen_lieu: [
      { ma_nguyen_lieu: 'NL07', ten_nguyen_lieu: 'Xoài cát Hòa Lộc', so_luong: 400, don_vi: 'g', gia: 32000 },
      { ma_nguyen_lieu: 'NL05', ten_nguyen_lieu: 'Tôm sú sống tự nhiên', so_luong: 200, don_vi: 'g', gia: 50000 }
    ]
  },
];

const sellersList = [
  { ma_nguoi_ban: 'SELLER_001', ten_nguoi_dung: 'Trần Thị Người Bán', ten_gian_hang: 'Sạp Thịt Cô Ba', ma_gian_hang: 'GH01', trang_thai: 'dang_hoat_dong', ngay_dang_ky: '2022-01-15', so_dien_thoai: '0901234567' },
  { ma_nguoi_ban: 'SELLER_002', ten_nguoi_dung: 'Lê Văn Bảy', ten_gian_hang: 'Vựa Rau Sạch Chú Bảy', ma_gian_hang: 'GH02', trang_thai: 'dang_hoat_dong', ngay_dang_ky: '2021-06-20', so_dien_thoai: '0902345678' },
  { ma_nguoi_ban: 'SELLER_003', ten_nguoi_dung: 'Phạm Thị Đại Dương', ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương', ma_gian_hang: 'GH03', trang_thai: 'dang_hoat_dong', ngay_dang_ky: '2023-03-01', so_dien_thoai: '0903456789' },
];

// ============================================================
// SERVER
// ============================================================

function buildSmartLocalSuggestions(rawMessage) {
  const lower = (rawMessage || '').toString().toLowerCase();
  const tokens = lower
    .split(/[\s,.;!?]+/)
    .map((t) => t.trim())
    .filter((t) => t.length >= 2 && !['nấu', 'món', 'mua', 'cần', 'cho', 'với', 'làm', 'hôm', 'nay'].includes(t));

  const matchedDishes = monAnList
    .filter((m) => tokens.some((t) => m.ten_mon_an.toLowerCase().includes(t)))
    .slice(0, 2)
    .map((m) => ({
      ma_mon_an: m.ma_mon_an,
      ten_mon_an: m.ten_mon_an,
      hinh_anh: m.hinh_anh,
    }));

  const matchedIngredients = ingredients
    .filter((i) => {
      const name = i.ten_nguyen_lieu.toLowerCase();
      return tokens.some((t) => name.includes(t));
    })
    .slice(0, 4);

  if (matchedIngredients.length === 0 && (lower.includes('kho') || lower.includes('thịt'))) {
    matchedIngredients.push(
      ingredients.find((i) => i.ma_nguyen_lieu === 'NL02'),
      ingredients.find((i) => i.ma_nguyen_lieu === 'NL08'),
      ingredients.find((i) => i.ma_nguyen_lieu === 'NL29')
    );
  } else if (matchedIngredients.length === 0 && (lower.includes('nấu') || lower.includes('gợi ý') || lower.includes('canh'))) {
    matchedIngredients.push(...ingredients.slice(0, 3));
  }

  return {
    mon_an: matchedDishes,
    nguyen_lieu: matchedIngredients.filter(Boolean).map((i) => ({
      ma_nguyen_lieu: i.ma_nguyen_lieu,
      ten_nguyen_lieu: i.ten_nguyen_lieu,
      don_vi: i.don_vi,
      dinh_luong: '1',
      hinh_anh: i.hinh_anh,
    })),
  };
}

function enrichAiSuggestions(rawSuggestions) {
  const src = rawSuggestions && typeof rawSuggestions === 'object' ? rawSuggestions : {};
  const rawDishes = Array.isArray(src.mon_an) ? src.mon_an : [];
  const rawIngredients = Array.isArray(src.nguyen_lieu) ? src.nguyen_lieu : [];

  const mon_an = rawDishes.map((d) => {
    const id = (d && d.ma_mon_an ? d.ma_mon_an : '').toString();
    const title = (d && d.ten_mon_an ? d.ten_mon_an : '').toString();
    const matchedDish =
      monAnList.find((m) => m.ma_mon_an === id) ||
      monAnList.find((m) => title && m.ten_mon_an.toLowerCase().includes(title.toLowerCase()));
    const img = (d && d.hinh_anh ? d.hinh_anh : '').toString() || (matchedDish ? matchedDish.hinh_anh : '');
    return {
      ma_mon_an: id || (matchedDish ? matchedDish.ma_mon_an : 'MA01'),
      ten_mon_an: title || (matchedDish ? matchedDish.ten_mon_an : 'Món gợi ý'),
      hinh_anh: img,
    };
  });

  const nguyen_lieu = rawIngredients.map((item) => {
    const id = (item && item.ma_nguyen_lieu ? item.ma_nguyen_lieu : '').toString();
    const name = (item && item.ten_nguyen_lieu ? item.ten_nguyen_lieu : '').toString();
    const matched =
      ingredients.find((i) => i.ma_nguyen_lieu === id) ||
      ingredients.find((i) => name && i.ten_nguyen_lieu.toLowerCase().includes(name.toLowerCase())) ||
      ingredients.find((i) => name && name.toLowerCase().includes(i.ten_nguyen_lieu.toLowerCase()));

    const resolvedId = matched ? matched.ma_nguyen_lieu : id;
    const stall = matched ? (stallMap[matched.ma_gian_hang] || stalls[0]) : null;

    return {
      ma_nguyen_lieu: resolvedId,
      ten_nguyen_lieu: matched ? matched.ten_nguyen_lieu : name,
      don_vi: (item && item.don_vi ? item.don_vi : matched ? matched.don_vi : '').toString(),
      dinh_luong: item && item.dinh_luong !== undefined ? String(item.dinh_luong) : '1',
      hinh_anh: (item && item.hinh_anh ? item.hinh_anh : matched ? matched.hinh_anh : '').toString(),
      gian_hang_suggest: stall
        ? {
            ma_gian_hang: stall.ma_gian_hang,
            ten_gian_hang: stall.ten_gian_hang,
            vi_tri: stall.vi_tri,
            gia: String(matched.gia_cuoi || matched.gia_goc || 0),
            don_vi_ban: matched.don_vi || 'Kg',
            so_luong: Number(matched.so_luong_ban || 10),
          }
        : null,
      actions: {
        can_view_detail: Boolean(resolvedId),
        can_add_to_cart: Boolean(resolvedId && stall),
        detail_endpoint: `/api/buyer/nguyen-lieu/${resolvedId}`,
        add_to_cart_endpoint: stall ? '/api/buyer/cart/items' : null,
      },
    };
  });

  return { mon_an, nguyen_lieu };
}

function sendJson(res, statusCode, data) {
  const json = JSON.stringify(data);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, PATCH, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization, Accept, X-Requested-With',
    'Content-Length': Buffer.byteLength(json)
  });
  res.end(json);
}

function meta(list, page = 1, limit = 12) {
  return { page, limit, total: list.length, hasNext: list.length > limit };
}

const server = http.createServer((req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, PATCH, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization, Accept, X-Requested-With'
    });
    return res.end();
  }

  const parsedUrl = new URL(req.url || '/', 'http://localhost');
  let pathname = parsedUrl.pathname || '/';
  if (pathname.length > 1 && pathname.endsWith('/')) pathname = pathname.slice(0, -1);
  const q = Object.fromEntries(parsedUrl.searchParams.entries());

  console.log(`[${new Date().toLocaleTimeString()}] ${req.method} ${pathname}`);

  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', async () => {
    let j = {};
    try { if (body) j = JSON.parse(body); } catch (_) {}

    // ─── HEALTH ─────────────────────────────────────────────────
    if (pathname === '/' || pathname === '/health') {
      return sendJson(res, 200, { status: 'ok', app: 'DNGO Local Mock Backend', time: new Date().toISOString() });
    }

    // ─── AUTH ────────────────────────────────────────────────────
    if (pathname === '/api/auth/login' && req.method === 'POST') {
      const username = (j.ten_dang_nhap || j.username || '').trim().toLowerCase();
      let userData = users[username];
      if (!userData) {
        // Dynamic user based on name patterns
        let role = 'nguoi_mua';
        if (username.includes('admin') || username.includes('quan')) role = 'quan_ly_cho';
        else if (username.includes('ban') || username.includes('sell')) role = 'nguoi_ban';
        userData = {
          user_id: 'USR_' + Math.floor(Math.random() * 9000 + 1000),
          ma_nguoi_dung: 'USR_DYN',
          sub: 'USR_DYN',
          buyer_id: 'BUYER_DYN',
          login_name: username,
          ten_dang_nhap: username,
          user_name: username,
          ten_nguoi_dung: username,
          role, vai_tro: role,
          phone: '0900000000', sdt: '0900000000',
          address: 'TP.HCM', dia_chi: 'TP.HCM',
          gender: 'M', gioi_tinh: 'M'
        };
      }
      const token = 'dngo_local_' + Buffer.from(username).toString('base64') + '_' + Date.now();
      return sendJson(res, 200, { token, data: userData });
    }

    if (pathname === '/api/auth/register' && req.method === 'POST') {
      const username = j.ten_dang_nhap || 'user_new';
      const role = j.role || 'nguoi_mua';
      return sendJson(res, 201, {
        token: 'dngo_local_' + Buffer.from(username).toString('base64'),
        data: {
          sub: 'USR_NEW', user_id: 'USR_NEW', ma_nguoi_dung: 'USR_NEW',
          buyer_id: 'BUYER_NEW', role, vai_tro: role,
          login_name: username, ten_dang_nhap: username,
          user_name: j.ten_nguoi_dung || username,
          ten_nguoi_dung: j.ten_nguoi_dung || username
        }
      });
    }

    if (pathname === '/api/auth/me') {
      return sendJson(res, 200, { data: users.nguoimua });
    }

    // ─── BUYER: CATEGORIES ──────────────────────────────────────
    if (pathname === '/api/buyer/danh-muc-nguyen-lieu') {
      return sendJson(res, 200, { data: categories, meta: meta(categories) });
    }

    if (pathname === '/api/buyer/danh-muc-mon-an') {
      return sendJson(res, 200, { data: monAnCategories, meta: meta(monAnCategories) });
    }

    // ─── BUYER: INGREDIENTS ─────────────────────────────────────
    if (pathname === '/api/buyer/nguyen-lieu' && req.method === 'GET') {
      let list = [...ingredients];
      if (q.ma_nhom_nguyen_lieu) list = list.filter(i => i.ma_nhom_nguyen_lieu === q.ma_nhom_nguyen_lieu);
      if (q.search) list = list.filter(i => i.ten_nguyen_lieu.toLowerCase().includes(q.search.toLowerCase()));
      return sendJson(res, 200, { data: list, meta: meta(list, parseInt(q.page) || 1, parseInt(q.limit) || 12) });
    }

    // Detail: /api/buyer/nguyen-lieu/{id}
    const ingDetailMatch = pathname.match(/^\/api\/buyer\/nguyen-lieu\/([^\/]+)$/);
    if (ingDetailMatch) {
      const id = ingDetailMatch[1];
      const ing = ingredients.find(i => i.ma_nguyen_lieu === id) || ingredients[0];
      const sellers = ingredientSellers[id] || ingredientSellers[ingredients[0].ma_nguyen_lieu] || [];
      return sendJson(res, 200, {
        success: true,
        detail: {
          ma_nguyen_lieu: ing.ma_nguyen_lieu,
          ten_nguyen_lieu: ing.ten_nguyen_lieu,
          don_vi: ing.don_vi,
          ma_nhom_nguyen_lieu: ing.ma_nhom_nguyen_lieu,
          ten_nhom_nguyen_lieu: ing.ten_nhom_nguyen_lieu,
          so_gian_hang: sellers.length,
          gia_goc: ing.gia_goc,
          gia_cuoi: ing.gia_cuoi,
          ngay_cap_nhat_moi_nhat: ing.ngay_cap_nhat,
          hinh_anh_moi_nhat: ing.hinh_anh
        },
        sellers: {
          data: sellers,
          meta: { page: 1, limit: 12, total: sellers.length, hasNext: false }
        }
      });
    }

    // ─── BUYER: DISHES ──────────────────────────────────────────
    if (pathname === '/api/buyer/mon-an' && req.method === 'GET') {
      let list = [...monAnList];
      if (q.ma_danh_muc_mon_an) list = list.filter(m => m.danh_muc && m.danh_muc.some(d => d.ma_danh_muc_mon_an === q.ma_danh_muc_mon_an));
      if (q.search) list = list.filter(m => m.ten_mon_an.toLowerCase().includes(q.search.toLowerCase()));
      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 12;
      return sendJson(res, 200, { data: list, meta: { page, limit, total: list.length, hasNext: list.length > limit } });
    }

    const monAnDetailMatch = pathname.match(/^\/api\/buyer\/mon-an\/([^\/]+)$/);
    if (monAnDetailMatch) {
      const id = monAnDetailMatch[1];
      const dish = monAnList.find(m => m.ma_mon_an === id) || monAnList[0];
      return sendJson(res, 200, {
        success: true,
        detail: {
          ma_mon_an: dish.ma_mon_an,
          ten_mon_an: dish.ten_mon_an,
          hinh_anh_moi_nhat: dish.hinh_anh,
          hinh_anh: dish.hinh_anh,
          khoang_thoi_gian: dish.khoang_thoi_gian || 30,
          do_kho: dish.do_kho || 'Trung bình',
          khau_phan_tieu_chuan: dish.khau_phan_tieu_chuan || 2,
          calories: dish.calories || 400,
          cach_thuc_hien: dish.cach_thuc_hien || '',
          danh_muc: dish.danh_muc || [],
          nguyen_lieu: dish.nguyen_lieu || []
        }
      });
    }

    // ─── BUYER: STALLS ──────────────────────────────────────────
    if (pathname === '/api/buyer/gian-hang' && req.method === 'GET') {
      return sendJson(res, 200, { data: stalls, meta: meta(stalls, 1, 30) });
    }

    const stallDetailMatch = pathname.match(/^\/api\/buyer\/gian-hang\/([^\/]+)$/);
    if (stallDetailMatch) {
      const id = stallDetailMatch[1];
      const stall = stalls.find(s => s.ma_gian_hang === id) || stalls[0];
      const products = stallIngredients[stall.ma_gian_hang] || [];
      return sendJson(res, 200, {
        success: true,
        detail: {
          ma_gian_hang: stall.ma_gian_hang,
          ten_gian_hang: stall.ten_gian_hang,
          vi_tri: stall.vi_tri,
          hinh_anh: stall.hinh_anh,
          danh_gia_tb: stall.danh_gia,
          ngay_dang_ky: stall.ngay_dang_ky,
          so_san_pham: stall.so_san_pham,
          so_danh_gia: stall.so_danh_gia,
          tinh_trang: stall.tinh_trang,
          cho: stall.cho
        },
        san_pham: {
          data: products,
          meta: { page: 1, limit: 12, total: products.length, hasNext: false }
        }
      });
    }

    // ─── BUYER: TIME SLOTS ──────────────────────────────────────
    if (pathname === '/api/buyer/time-slots') {
      return sendJson(res, 200, timeSlots);
    }

    // ─── BUYER: CART ────────────────────────────────────────────
    if (pathname === '/api/buyer/cart' || pathname === '/api/buyer/cart/') {
      if (req.method === 'GET') {
        const total = cartItems.reduce((s, it) => s + it.price * it.cart_quantity, 0);
        return sendJson(res, 200, {
          success: true,
          cart_id: 'CART_001',
          total_amount: total,
          items: cartItems
        });
      }
    }

    if (pathname === '/api/buyer/cart/items' && req.method === 'POST') {
      const ingId = j.ingredient_id;
      const stallId = j.stall_id;
      const qty = j.cart_quantity || 1;
      const ing = ingredients.find(i => i.ma_nguyen_lieu === ingId) || ingredients[0];
      const stall = stalls.find(s => s.ma_gian_hang === stallId) || stalls[0];
      const existing = cartItems.find(c => c.ingredient_id === ing.ma_nguyen_lieu && c.stall_id === stall.ma_gian_hang);
      if (existing) {
        existing.cart_quantity += qty;
      } else {
        cartItems.push({
          cart_item_id: 'CI_' + Date.now(),
          ingredient_id: ing.ma_nguyen_lieu,
          ingredient_name: ing.ten_nguyen_lieu,
          stall_id: stall.ma_gian_hang,
          stall_name: stall.ten_gian_hang,
          ma_cho: 'C01',
          cart_quantity: qty,
          price: ing.gia_goc,
          line_total: ing.gia_goc * qty,
          hinh_anh: ing.hinh_anh
        });
      }
      return sendJson(res, 200, { success: true, message: 'Thêm vào giỏ hàng thành công!' });
    }

    if (pathname === '/api/buyer/cart/checkout' && req.method === 'POST') {
      const orderId = 'DH' + (orderIdCounter++);
      const maThanhToan = 'PAY_' + Date.now();
      
      let recipientObj = j.recipient || {};
      let recipientName = recipientObj.name || 'Nguyễn Văn Người Mua';
      let recipientPhone = recipientObj.phone || '0912345678';
      let recipientAddress = j.delivery_address || recipientObj.address || '123 Đường Hai Bà Trưng, Quận 1, TP.HCM';

      const orderItems = (cartItems.length > 0 ? cartItems : [
        {
          ma_nguyen_lieu: 'NL01',
          ten_nguyen_lieu: 'Thịt ba chỉ bò Úc',
          so_luong: 1,
          don_gia: 220000,
          gia_cuoi: 220000,
          thanh_tien: 220000,
          hinh_anh: 'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=400'
        }
      ]).map(it => ({
        ma_nguyen_lieu: it.ingredient_id || it.ma_nguyen_lieu || 'NL01',
        ten_nguyen_lieu: it.ingredient_name || it.ten_nguyen_lieu || 'Nguyên liệu',
        so_luong: it.cart_quantity || it.so_luong || 1,
        don_gia: it.price || it.don_gia || 220000,
        gia_cuoi: it.price || it.don_gia || 220000,
        thanh_tien: it.line_total || it.thanh_tien || (it.price || 220000) * (it.cart_quantity || 1),
        hinh_anh: it.hinh_anh || 'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=400'
      }));

      const total = orderItems.reduce((s, it) => s + it.thanh_tien, 0);

      const newOrder = {
        order_id: orderId,
        ma_don_hang: orderId,
        tong_tien: total,
        total_price: total,
        tinh_trang_don_hang: 'chua_xac_nhan',
        order_status: 'chua_xac_nhan',
        ngay_tao: new Date().toISOString().replace('T', ' ').substring(0, 19),
        delivery_time: new Date().toISOString(),
        thoi_gian_giao_hang: new Date().toISOString(),
        delivery_address: JSON.stringify({
          name: recipientName,
          phone: recipientPhone,
          address: recipientAddress
        }),
        dia_chi_giao_hang: JSON.stringify({
          name: recipientName,
          phone: recipientPhone,
          address: recipientAddress
        }),
        nguoi_mua: {
          ma_nguoi_mua: 'BUYER_001',
          ten_nguoi_dung: recipientName,
          sdt: recipientPhone
        },
        thanh_toan: {
          hinh_thuc: j.payment_method || 'tien_mat',
          hinh_thuc_text: (j.payment_method === 'vnpay') ? 'VNPay' : 'Tiền mặt khi nhận hàng (COD)',
          da_thanh_toan: j.payment_method === 'vnpay',
          ma_thanh_toan: maThanhToan
        },
        nguyen_lieu: orderItems,
        chi_tiet_don_hang: orderItems
      };

      // ĐỒNG BỘ: Thêm ngay đơn hàng mới vào đầu danh sách để cả Người Mua và Người Bán đều thấy
      orders.unshift(newOrder);

      // Xóa giỏ hàng
      cartItems = [];

      return sendJson(res, 200, {
        success: true,
        order_id: orderId,
        ma_don_hang: orderId,
        ma_thanh_toan: maThanhToan,
        tong_tien: total,
        items_checkout: orderItems.length,
        items_remaining: 0,
        message: 'Đặt hàng thành công!'
      });
    }

    // ─── VNPAY PAYMENT ──────────────────────────────────────────
    if (pathname === '/vnpay/checkout' || pathname === '/api/payment/vnpay/checkout') {
      const maThanhToan = j.order_id || 'PAY_' + Date.now();
      return sendJson(res, 200, {
        success: true,
        redirect: 'http://localhost:8000/vnpay/mock-success?ma_thanh_toan=' + maThanhToan,
        ma_thanh_toan: maThanhToan,
        amount: 220000
      });
    }

    if (pathname === '/vnpay/mock-success' || pathname === '/vnpay/success') {
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
      return res.end(`
        <!DOCTYPE html>
        <html>
          <head><meta charset="utf-8"><title>Thanh toán VNPay thành công</title></head>
          <body style="font-family: -apple-system, sans-serif; text-align: center; padding: 60px 20px;">
            <div style="font-size: 64px;">✅</div>
            <h1 style="color: #00B40F; margin: 16px 0;">Thanh toán VNPay thành công!</h1>
            <p style="color: #666; font-size: 16px;">Đơn hàng của bạn đã được ghi nhận và gửi đến tiểu thương.</p>
            <p style="margin-top: 32px;"><a href="javascript:window.close()" style="background: #00B40F; color: white; padding: 12px 24px; border-radius: 8px; text-decoration: none; font-weight: bold;">Quay lại ứng dụng</a></p>
          </body>
        </html>
      `);
    }

    if (pathname === '/vnpay/return') {
      return sendJson(res, 200, {
        success: true,
        message: 'Giao dịch thành công',
        ma_don_hang: q.ma_don_hang || (orders[0] ? orders[0].ma_don_hang : 'DH1001'),
        clear_cart: true
      });
    }

    // ─── REVIEWS ────────────────────────────────────────────────
    if (pathname.includes('/reviews')) {
      return sendJson(res, 200, {
        success: true,
        data: [
          { ma_danh_gia: 'DG01', ten_nguoi_mua: 'Nguyễn Văn Người Mua', so_sao: 5, noi_dung: 'Thịt bò rất tươi, thái đều đẹp mắt!', ngay_tao: '2026-10-23' },
          { ma_danh_gia: 'DG02', ten_nguoi_mua: 'Trần Thị Khách', so_sao: 5, noi_dung: 'Sạp giao hàng siêu nhanh, rất uy tín', ngay_tao: '2026-10-22' }
        ],
        rating: 4.9,
        total_reviews: 48
      });
    }

    // DELETE cart item: /api/buyer/cart/{cart_item_id}
    const cartItemMatch = pathname.match(/^\/api\/buyer\/cart\/([^\/]+)$/);
    if (cartItemMatch && req.method === 'DELETE') {
      const itemId = cartItemMatch[1];
      cartItems = cartItems.filter(c => c.cart_item_id !== itemId);
      return sendJson(res, 200, { success: true, message: 'Đã xóa khỏi giỏ hàng' });
    }

    // PUT update cart item qty
    if (cartItemMatch && req.method === 'PUT') {
      const itemId = cartItemMatch[1];
      const item = cartItems.find(c => c.cart_item_id === itemId);
      if (item && j.cart_quantity) {
        item.cart_quantity = j.cart_quantity;
        item.line_total = item.price * item.cart_quantity;
      }
      return sendJson(res, 200, { success: true });
    }

    // ─── BUYER: ORDERS ──────────────────────────────────────────
    if (pathname === '/api/buyer/orders' || pathname === '/api/orders') {
      if (req.method === 'GET') {
        return sendJson(res, 200, { success: true, data: orders, meta: meta(orders, 1, 10) });
      }
    }

    const orderDetailMatch = pathname.match(/^\/api\/orders\/([^\/]+)$/) || pathname.match(/^\/api\/buyer\/orders\/([^\/]+)$/);
    if (orderDetailMatch && req.method === 'GET') {
      const id = orderDetailMatch[1];
      const order = orders.find(o => o.order_id === id || o.ma_don_hang === id) || orders[0];
      return sendJson(res, 200, {
        success: true,
        order: order,
        data: order,
        ma_don_hang: order ? order.ma_don_hang : id,
        trang_thai: order ? (order.order_status || order.tinh_trang_don_hang) : 'da_thanh_toan',
        tong_tien: order ? order.tong_tien : 220000
      });
    }

    if (orderDetailMatch && req.method === 'DELETE') {
      return sendJson(res, 200, { success: true, message: 'Đã huỷ đơn hàng' });
    }

    // ─── SELLER: ORDERS & SYNC ──────────────────────────────────
    if (pathname === '/api/seller/orders') {
      const statusFilter = q.status;
      let filtered = orders;
      if (statusFilter) {
        filtered = orders.filter(o => o.order_status === statusFilter || o.tinh_trang_don_hang === statusFilter);
      }
      return sendJson(res, 200, {
        success: true,
        data: filtered,
        meta: meta(filtered, 1, 50)
      });
    }

    // Confirm order endpoint: POST /api/seller/orders/:id/confirm
    const sellerOrderConfirmMatch = pathname.match(/^\/api\/seller\/orders\/([^\/]+)\/confirm$/);
    if (sellerOrderConfirmMatch && req.method === 'POST') {
      const id = sellerOrderConfirmMatch[1];
      const ord = orders.find(o => o.order_id === id || o.ma_don_hang === id);
      if (ord) {
        ord.order_status = 'da_xac_nhan';
        ord.tinh_trang_don_hang = 'da_xac_nhan';
      }
      return sendJson(res, 200, {
        success: true,
        message: 'Xác nhận đơn hàng thành công',
        data: {
          order_id: id,
          ma_don_hang: id,
          order_status: 'da_xac_nhan',
          tinh_trang_don_hang: 'da_xac_nhan',
          total_price: ord ? ord.tong_tien : 220000,
          shipper_assigned: {
            ma_shipper: 'SHIP_01',
            ten_shipper: 'Trần Văn Giao Hàng',
            sdt: '0987654321'
          }
        }
      });
    }

    // Rejection reasons endpoint: GET /api/seller/rejection-reasons
    if (pathname === '/api/seller/rejection-reasons') {
      return sendJson(res, 200, {
        success: true,
        reasons: [
          { code: 'OUT_OF_STOCK', label: 'Hết hàng', description: 'Một hoặc nhiều mặt hàng trong đơn đã hết' },
          { code: 'SHOP_CLOSED', label: 'Sạp đóng cửa', description: 'Sạp đã nghỉ bán hôm nay' },
          { code: 'CANNOT_DELIVER', label: 'Không kịp chuẩn bị', description: 'Khung giờ giao không phù hợp' },
          { code: 'OTHER', label: 'Lý do khác', description: 'Lý do cá nhân hoặc bất khả kháng' }
        ]
      });
    }

    // Reject order endpoint: POST /api/seller/orders/:id/reject
    const sellerOrderRejectMatch = pathname.match(/^\/api\/seller\/orders\/([^\/]+)\/reject$/);
    if (sellerOrderRejectMatch && req.method === 'POST') {
      const id = sellerOrderRejectMatch[1];
      const ord = orders.find(o => o.order_id === id || o.ma_don_hang === id);
      if (ord) {
        ord.order_status = 'da_huy';
        ord.tinh_trang_don_hang = 'da_huy';
      }
      return sendJson(res, 200, {
        success: true,
        message: 'Từ chối đơn hàng thành công',
        data: {
          order_id: id,
          ma_don_hang: id,
          order_status: 'da_huy',
          tinh_trang_don_hang: 'da_huy',
          ly_do_huy: j.reason_code || 'Hết hàng',
          can_hoan_tien: true
        }
      });
    }

    // Seller order detail: GET /api/seller/orders/:id
    const sellerOrderDetailMatch = pathname.match(/^\/api\/seller\/orders\/([^\/]+)$/);
    if (sellerOrderDetailMatch) {
      const id = sellerOrderDetailMatch[1];
      const ord = orders.find(o => o.order_id === id || o.ma_don_hang === id) || orders[0];
      if (req.method === 'GET') {
        return sendJson(res, 200, { success: true, data: ord });
      }
      if (req.method === 'PUT') {
        return sendJson(res, 200, { success: true, message: 'Cập nhật trạng thái thành công' });
      }
    }

    // ─── SELLER PRODUCT CRUD ──────────────────────────────────────

    // GET /api/seller/products  OR  GET /api/seller/nguyen-lieu
    if ((pathname === '/api/seller/products' || pathname === '/api/seller/nguyen-lieu') && req.method === 'GET') {
      // Filter by category if query param provided
      const maNhom = q.ma_nhom_nguyen_lieu || q.category_id;
      let list = stallIngredients['GH01'] || [];
      if (maNhom) {
        list = list.filter(item => item.ma_nhom_nguyen_lieu === maNhom);
      }
      const page = parseInt(q.page || '1', 10);
      const limit = parseInt(q.limit || '12', 10);
      return sendJson(res, 200, {
        success: true,
        data: list,
        meta: { page, limit, total: list.length, hasNext: false }
      });
    }

    // POST /api/seller/products  — thêm sản phẩm mới
    if ((pathname === '/api/seller/products' || pathname === '/api/seller/nguyen-lieu') && req.method === 'POST') {
      const body = j;
      const maNL = body.ma_nguyen_lieu || ('NL' + Date.now());
      // Tìm tên nguyên liệu từ danh sách ingredients gốc
      const baseIng = ingredients.find(i => i.ma_nguyen_lieu === body.ma_nguyen_lieu);
      const tenNL = baseIng ? baseIng.ten_nguyen_lieu : (body.ten_nguyen_lieu || maNL);
      const maNhomNL = baseIng ? baseIng.ma_nhom_nguyen_lieu : (body.ma_nhom_nguyen_lieu || 'CAT01');
      const tenNhom = baseIng ? baseIng.ten_nhom_nguyen_lieu : (body.ten_nhom_nguyen_lieu || '');
      const hinhAnh = body.hinh_anh || (baseIng ? baseIng.hinh_anh : 'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=400');
      const giaGoc = parseInt(body.gia_goc || 0, 10);
      const phanTram = parseInt(body.phan_tram_giam_gia || 0, 10);
      const giaCuoi = Math.round(giaGoc * (1 - phanTram / 100));
      const newItem = {
        ma_nguyen_lieu: maNL,
        ten_nguyen_lieu: tenNL,
        don_vi: body.don_vi_ban || 'Kg',
        don_vi_ban: body.don_vi_ban || 'Kg',
        ma_nhom_nguyen_lieu: maNhomNL,
        ten_nhom_nguyen_lieu: tenNhom,
        ma_gian_hang: 'GH01', stall_id: 'GH01',
        gia_goc: giaGoc,
        gia_cuoi: giaCuoi,
        so_luong_ban: parseInt(body.so_luong_ban || 0, 10),
        phan_tram_giam_gia: phanTram,
        hinh_anh: hinhAnh,
        ngay_cap_nhat: new Date().toISOString().substring(0, 10),
        thoi_gian_bat_dau_giam: body.thoi_gian_bat_dau_giam || null,
        thoi_gian_ket_thuc_giam: body.thoi_gian_ket_thuc_giam || null,
      };
      if (!stallIngredients['GH01']) stallIngredients['GH01'] = [];
      stallIngredients['GH01'].push(newItem);
      // Also push to global ingredients so buyer side sees it
      ingredients.push(Object.assign({}, newItem, { id: maNL, so_gian_hang: 1 }));
      return sendJson(res, 201, { success: true, message: 'Thêm sản phẩm thành công', data: newItem });
    }

    // PATCH or PUT /api/seller/products/:id — cập nhật sản phẩm
    const sellerProductUpdateMatch = pathname.match(/^\/api\/seller\/products\/([^/]+)$/);
    if (sellerProductUpdateMatch && (req.method === 'PATCH' || req.method === 'PUT')) {
      const pid = sellerProductUpdateMatch[1];
      const body = j;
      const ghList = stallIngredients['GH01'] || [];
      const idx = ghList.findIndex(i => i.ma_nguyen_lieu === pid);
      if (idx !== -1) {
        const old = ghList[idx];
        const giaGoc = parseInt(body.gia_goc !== undefined ? body.gia_goc : old.gia_goc, 10);
        const phanTram = parseInt(body.phan_tram_giam_gia !== undefined ? body.phan_tram_giam_gia : old.phan_tram_giam_gia, 10);
        const giaCuoi = Math.round(giaGoc * (1 - phanTram / 100));
        const updated = Object.assign({}, old, {
          gia_goc: giaGoc,
          gia_cuoi: giaCuoi,
          so_luong_ban: parseInt(body.so_luong_ban !== undefined ? body.so_luong_ban : old.so_luong_ban, 10),
          don_vi_ban: body.don_vi_ban || old.don_vi_ban,
          don_vi: body.don_vi_ban || old.don_vi,
          phan_tram_giam_gia: phanTram,
          hinh_anh: body.hinh_anh || old.hinh_anh,
          ngay_cap_nhat: new Date().toISOString().substring(0, 10),
          thoi_gian_bat_dau_giam: body.thoi_gian_bat_dau_giam || old.thoi_gian_bat_dau_giam || null,
          thoi_gian_ket_thuc_giam: body.thoi_gian_ket_thuc_giam || old.thoi_gian_ket_thuc_giam || null,
        });
        stallIngredients['GH01'][idx] = updated;
        // Sync to global ingredients
        const gIdx = ingredients.findIndex(i => i.ma_nguyen_lieu === pid);
        if (gIdx !== -1) {
          ingredients[gIdx] = Object.assign({}, ingredients[gIdx], updated);
        }
        return sendJson(res, 200, { success: true, message: 'Cập nhật thành công', data: updated });
      }
      return sendJson(res, 200, { success: true, message: 'Cập nhật thành công (not found, ignored)' });
    }

    // DELETE /api/seller/products/:id
    const sellerProductDeleteMatch = pathname.match(/^\/api\/seller\/products\/([^/]+)$/);
    if (sellerProductDeleteMatch && req.method === 'DELETE') {
      const pid = sellerProductDeleteMatch[1];
      if (stallIngredients['GH01']) {
        stallIngredients['GH01'] = stallIngredients['GH01'].filter(i => i.ma_nguyen_lieu !== pid);
      }
      const gIdx = ingredients.findIndex(i => i.ma_nguyen_lieu === pid);
      if (gIdx !== -1) ingredients.splice(gIdx, 1);
      return sendJson(res, 200, { success: true, message: 'Xóa sản phẩm thành công' });
    }

    // ─── SELLER LEGACY nguyen-lieu CRUD (fallback) ────────────────
    if (pathname.startsWith('/api/seller/nguyen-lieu') && req.method === 'POST') {
      return sendJson(res, 201, { success: true, message: 'Thêm nguyên liệu thành công' });
    }

    if (pathname.startsWith('/api/seller/nguyen-lieu') && req.method === 'PUT') {
      return sendJson(res, 200, { success: true, message: 'Cập nhật nguyên liệu thành công' });
    }

    if (pathname.startsWith('/api/seller/nguyen-lieu') && req.method === 'DELETE') {
      return sendJson(res, 200, { success: true, message: 'Xóa nguyên liệu thành công' });
    }

    // ─── UPLOAD IMAGES ────────────────────────────────────────────
    if (pathname === '/api/upload/multiple' && req.method === 'POST') {
      const mockUrls = [
        'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=400',
        'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=400',
        'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400',
        'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?w=400',
      ];
      const randomUrl = mockUrls[Math.floor(Math.random() * mockUrls.length)];
      return sendJson(res, 200, {
        success: true,
        data: { urls: [randomUrl], url: randomUrl }
      });
    }

    if (pathname === '/api/seller/nhom-nguyen-lieu') {
      return sendJson(res, 200, { success: true, data: categories, meta: meta(categories) });
    }

    if (pathname === '/api/seller/revenue') {
      const fromDateStr = q.from_date || '2026-10-18';
      const toDateStr = q.to_date || '2026-10-24';
      
      const start = new Date(fromDateStr);
      const end = new Date(toDateStr);
      const current = new Date(start);

      const days = [];
      const sampleDailyAmounts = [450000, 320000, 680000, 510000, 890000, 620000, 750000];
      let dayIdx = 0;
      let calculatedTotal = 0;

      while (current <= end && days.length < 32) {
        const dateStr = current.toISOString().substring(0, 10);
        // Kiểm tra xem ngày này có đơn hàng thực tế không
        const dayOrders = orders.filter(o => o.order_status !== 'da_huy' && (o.ngay_tao || '').startsWith(dateStr));
        const daySum = dayOrders.reduce((sum, o) => sum + (o.tong_tien || 0), 0);
        const revenue = daySum > 0 ? daySum : sampleDailyAmounts[dayIdx % sampleDailyAmounts.length];

        days.push({
          ngay: dateStr,
          doanh_thu: revenue,
          so_don_hang: dayOrders.length > 0 ? dayOrders.length : Math.max(1, Math.floor(revenue / 200000))
        });

        calculatedTotal += revenue;
        current.setDate(current.getDate() + 1);
        dayIdx++;
      }

      if (days.length === 0) {
        const todayKey = new Date().toISOString().substring(0, 10);
        days.push({ ngay: todayKey, doanh_thu: 1250000, so_don_hang: 5 });
        calculatedTotal = 1250000;
      }

      return sendJson(res, 200, {
        success: true,
        tong_doanh_thu: calculatedTotal,
        chi_tiet: days,
        data: {
          tong_doanh_thu: calculatedTotal,
          today: days[days.length - 1].doanh_thu,
          this_week: calculatedTotal,
          this_month: calculatedTotal * 3,
          total_orders: orders.length,
          chi_tiet: days
        }
      });
    }

    if (pathname === '/api/seller/stall/status' && req.method === 'PATCH') {
      return sendJson(res, 200, { success: true, message: 'Cập nhật trạng thái gian hàng thành công' });
    }

    if (pathname === '/api/seller/stall' || pathname === '/api/seller/gian-hang') {
      return sendJson(res, 200, { success: true, data: stalls[0] });
    }

    if (pathname.startsWith('/api/seller/nguyen-lieu') && req.method === 'POST') {
      return sendJson(res, 201, { success: true, message: 'Thêm nguyên liệu thành công' });
    }

    if (pathname.startsWith('/api/seller/nguyen-lieu') && req.method === 'PUT') {
      return sendJson(res, 200, { success: true, message: 'Cập nhật nguyên liệu thành công' });
    }

    if (pathname.startsWith('/api/seller/nguyen-lieu') && req.method === 'DELETE') {
      return sendJson(res, 200, { success: true, message: 'Xóa nguyên liệu thành công' });
    }

    if (pathname === '/api/seller/nhom-nguyen-lieu') {
      return sendJson(res, 200, { data: categories, meta: meta(categories) });
    }

    if (pathname === '/api/seller/reviews') {
      return sendJson(res, 200, {
        data: [
          { ma_danh_gia: 'DG001', ten_nguoi_mua: 'Nguyễn Văn A', noi_dung: 'Thịt tươi ngon lắm!', so_sao: 5, ngay_tao: '2026-10-20' },
          { ma_danh_gia: 'DG002', ten_nguoi_mua: 'Trần Thị B', noi_dung: 'Giao hàng nhanh, đóng gói cẩn thận', so_sao: 4, ngay_tao: '2026-10-18' }
        ],
        meta: { page: 1, limit: 10, total: 2, hasNext: false }
      });
    }

    // ─── MARKET MANAGER ENDPOINTS ────────────────────────────────
    if (pathname === '/api/market-manager/market') {
      return sendJson(res, 200, {
        success: true,
        data: {
          market_id: 'C01', ma_cho: 'C01',
          market_name: 'Chợ Bến Thành', ten_cho: 'Chợ Bến Thành',
          address: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
          dia_chi: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
          total_stalls: 120, so_gian_hang: 120,
          active_stalls: 98, so_gian_hang_hoat_dong: 98,
          manager_name: 'Ban Quản Lý Chợ Bến Thành',
          phone: '028 3822 0012', so_dien_thoai: '028 3822 0012',
          open_time: '06:00', close_time: '19:00'
        }
      });
    }

    if (pathname === '/api/market-manager/map') {
      return sendJson(res, 200, {
        success: true,
        data: {
          market_id: 'C01', ma_cho: 'C01',
          zones: [
            { zone_id: 'A', ma_khu_vuc: 'A', zone_name: 'Khu A - Thịt tươi', ten_khu_vuc: 'Khu A - Thịt tươi', total_stalls: 30, stalls: stalls.slice(0,1) },
            { zone_id: 'B', ma_khu_vuc: 'B', zone_name: 'Khu B - Rau củ quả', ten_khu_vuc: 'Khu B - Rau củ quả', total_stalls: 40, stalls: stalls.slice(1,2) },
            { zone_id: 'C', ma_khu_vuc: 'C', zone_name: 'Khu C - Hải sản', ten_khu_vuc: 'Khu C - Hải sản', total_stalls: 30, stalls: stalls.slice(2,3) }
          ]
        }
      });
    }

    if (pathname === '/api/market-manager/sellers') {
      return sendJson(res, 200, { data: sellersList, meta: meta(sellersList) });
    }

    if (pathname === '/api/market-manager/users') {
      return sendJson(res, 200, { data: sellersList, meta: meta(sellersList) });
    }

    if (pathname.startsWith('/api/market-manager/stalls') && req.method === 'PUT') {
      return sendJson(res, 200, { success: true, message: 'Cập nhật gian hàng thành công' });
    }

    // ─── SEARCH ──────────────────────────────────────────────────
    if (pathname === '/api/buyer/search') {
      const keyword = q.q || q.keyword || q.search || '';
      const ingResults = ingredients.filter(i => i.ten_nguyen_lieu.toLowerCase().includes(keyword.toLowerCase()));
      const stallResults = stalls.filter(s => s.ten_gian_hang.toLowerCase().includes(keyword.toLowerCase()));
      return sendJson(res, 200, { success: true, nguyen_lieu: ingResults, gian_hang: stallResults });
    }

    // ─── USER PROFILE ────────────────────────────────────────────
    if (pathname === '/api/auth/profile' || pathname === '/api/user/profile') {
      if (req.method === 'PUT' || req.method === 'PATCH') {
        return sendJson(res, 200, { success: true, message: 'Cập nhật hồ sơ thành công' });
      }
      return sendJson(res, 200, { success: true, data: users.nguoimua });
    }

    // ─── AI CHATBOT (Gemini 2.5 Flash Proxy + Local Fallback) ──────
    if ((pathname === '/api/chat/chat' || pathname === '/aiChat') && req.method === 'POST') {
      const rawMessage = (j.message || '').toString().trim();
      if (!rawMessage) {
        return sendJson(res, 400, { success: false, message: 'Thiếu nội dung tin nhắn' });
      }
      const conversationId = (j.conversation_id || `conv_local_${Date.now()}`).toString();
      const apiKey = (process.env.GEMINI_API_KEY || '').trim();

      if (apiKey) {
        try {
          const catalogContext = ingredients.map((i) => ({
            ma_nguyen_lieu: i.ma_nguyen_lieu,
            ten_nguyen_lieu: i.ten_nguyen_lieu,
            don_vi: i.don_vi,
            gia_cuoi: i.gia_cuoi,
          }));
          const historyItems = Array.isArray(j.history)
            ? j.history
                .filter((h) => h && typeof h.content === 'string' && h.content.trim())
                .map((h) => ({
                  role: h.role === 'assistant' ? 'model' : 'user',
                  parts: [{ text: h.content }],
                }))
            : [];

          const geminiPayload = {
            systemInstruction: {
              parts: [
                {
                  text: `Bạn là trợ lý đi chợ thông minh DNGO.
Hãy trả lời bằng tiếng Việt ngắn gọn, hữu ích và LUÔN trả về JSON hợp lệ theo schema:
{
  "response_type": "text" | "suggestions",
  "message": "câu trả lời cho người dùng",
  "suggestions": {
    "mon_an": [{"ma_mon_an": "", "ten_mon_an": "", "hinh_anh": ""}],
    "nguyen_lieu": [{"ma_nguyen_lieu": "", "ten_nguyen_lieu": "", "don_vi": "", "dinh_luong": ""}]
  }
}
Danh sách nguyên liệu tham khảo trong chợ: ${JSON.stringify(catalogContext)}`,
                },
              ],
            },
            contents: [
              ...historyItems,
              { role: 'user', parts: [{ text: rawMessage }] },
            ],
            generationConfig: {
              responseMimeType: 'application/json',
            },
          };

          let geminiRes = null;
          for (let attempt = 0; attempt < 2; attempt++) {
            geminiRes = await fetch(
              `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(apiKey)}`,
              {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(geminiPayload),
              }
            );
            if (geminiRes.status === 429) {
              return sendJson(res, 429, {
                success: false,
                message: 'Hệ thống AI đang quá tải (429). Vui lòng thử lại sau.',
              });
            }
            if (geminiRes.ok) break;
            if ((geminiRes.status === 503 || geminiRes.status >= 500) && attempt === 0) {
              console.warn(`  ⚠️ [GEMINI ${geminiRes.status}] Retrying in 700ms...`);
              await new Promise((resolve) => setTimeout(resolve, 700));
              continue;
            }
            break;
          }

          if (geminiRes && geminiRes.ok) {
            const geminiData = await geminiRes.json();
            const firstText =
              geminiData?.candidates?.[0]?.content?.parts?.[0]?.text || '';
            let parsed;
            try {
              parsed = JSON.parse(firstText);
            } catch (_) {
              parsed = {
                response_type: 'text',
                message: firstText,
                suggestions: { mon_an: [], nguyen_lieu: [] },
              };
            }

            return sendJson(res, 200, {
              success: true,
              response_type: parsed.response_type || 'text',
              message: parsed.message || '',
              conversation_id: conversationId,
              suggestions: enrichAiSuggestions(parsed.suggestions),
            });
          }

          if (geminiRes) {
            const errText = await geminiRes.text();
            console.warn(`  ⚠️ [GEMINI ${geminiRes.status}] Fallback sang gợi ý cục bộ: ${errText}`);
          }
        } catch (err) {
          console.warn('  ⚠️ [GEMINI PROXY ERROR] Fallback sang gợi ý cục bộ:', err.message || err);
        }
      }

      const smartFallback = buildSmartLocalSuggestions(rawMessage);
      const hasAny =
        smartFallback.mon_an.length > 0 || smartFallback.nguyen_lieu.length > 0;
      return sendJson(res, 200, {
        success: true,
        response_type: hasAny ? 'suggestions' : 'text',
        message: hasAny
          ? `DNGO gợi ý các nguyên liệu phù hợp nhất cho "${rawMessage}":`
          : `Mình đã ghi nhận yêu cầu "${rawMessage}". Bạn muốn tìm nguyên liệu hay món ăn cụ thể nào?`,
        conversation_id: conversationId,
        suggestions: enrichAiSuggestions(smartFallback),
      });
    }

    // ─── CATCH-ALL ───────────────────────────────────────────────
    console.log(`  ⚠️  [UNMATCHED] ${req.method} ${pathname}`);
    return sendJson(res, 200, { success: true, data: [], message: 'OK (mock fallback)' });
  });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log('\n🚀 ═══════════════════════════════════════════');
  console.log(`   DNGO Local Mock Backend chạy tại port ${PORT}`);
  console.log(`   http://localhost:${PORT}/api`);
  console.log('═══════════════════════════════════════════\n');
  console.log('📋 Tài khoản demo:');
  console.log('   nguoimua / (bất kỳ mật khẩu) → Người mua');
  console.log('   nguoiban / (bất kỳ mật khẩu) → Người bán');
  console.log('   admin    / (bất kỳ mật khẩu) → Quản lý chợ\n');
});
