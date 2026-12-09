const fs = require('fs');
const path = require('path');

const stalls = [
  {
    id: 'GH01',
    ma_gian_hang: 'GH01',
    stall_code: 'A-12',
    ten_gian_hang: 'Sạp Thịt Cô Ba',
    ownerName: 'Trần Thị Người Bán',
    category: 'Thịt & Trứng tươi',
    vi_tri: 'Khu A - Số 12',
    so_dien_thoai: '0901234567',
    dia_chi: 'Kiot A12 - Chợ Bến Thành',
    danh_gia: 4.9,
    rating: 4.9,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 16,
    so_danh_gia: 128,
    monthly_tax: 600000,
    grid_row: 0,
    grid_col: 0,
    grid_floor: 1,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'assets/img/shop_seller_1.png',
    ngay_dang_ky: '2022-01-15',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' },
  },
  {
    id: 'GH02',
    ma_gian_hang: 'GH02',
    stall_code: 'B-05',
    ten_gian_hang: 'Vựa Rau Sạch Chú Bảy',
    ownerName: 'Nguyễn Văn Bảy',
    category: 'Rau củ & Trái cây',
    vi_tri: 'Khu B - Số 05',
    so_dien_thoai: '0902345678',
    dia_chi: 'Kiot B05 - Chợ Bến Thành',
    danh_gia: 4.8,
    rating: 4.8,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 18,
    so_danh_gia: 203,
    monthly_tax: 450000,
    grid_row: 0,
    grid_col: 1,
    grid_floor: 1,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'assets/img/ingredient_category_rau_cu.png',
    ngay_dang_ky: '2021-06-20',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' },
  },
  {
    id: 'GH03',
    ma_gian_hang: 'GH03',
    stall_code: 'C-01',
    ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương',
    ownerName: 'Lê Minh Hải',
    category: 'Hải sản tươi sống',
    vi_tri: 'Khu C - Số 01',
    so_dien_thoai: '0903456789',
    dia_chi: 'Kiot C01 - Chợ Bến Thành',
    danh_gia: 5.0,
    rating: 5.0,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 11,
    so_danh_gia: 89,
    monthly_tax: 750000,
    grid_row: 1,
    grid_col: 0,
    grid_floor: 1,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'assets/img/ingredient_category_thuy_san-42d575.png',
    ngay_dang_ky: '2023-03-01',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' },
  },
  {
    id: 'GH04',
    ma_gian_hang: 'GH04',
    stall_code: 'D-03',
    ten_gian_hang: 'Tạp Hóa & Gia Vị Bà Tư',
    ownerName: 'Phạm Thị Tư',
    category: 'Gia vị & Đồ khô',
    vi_tri: 'Khu D - Số 03',
    so_dien_thoai: '0904567890',
    dia_chi: 'Kiot D03 - Chợ Bến Thành',
    danh_gia: 4.7,
    rating: 4.7,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 11,
    so_danh_gia: 64,
    monthly_tax: 400000,
    grid_row: 1,
    grid_col: 1,
    grid_floor: 1,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'assets/img/ingredient_category_gia_vi-122bd9.png',
    ngay_dang_ky: '2022-09-10',
    cho: { ma_cho: 'C01', ten_cho: 'Chợ Bến Thành', dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM' },
  },
  {
    id: 'GH05',
    ma_gian_hang: 'GH05',
    stall_code: 'H-02',
    ten_gian_hang: 'Sạp Đặc Sản Miền Trung',
    ownerName: 'Võ Thị Lan',
    category: 'Gia vị & Đồ khô',
    vi_tri: 'Tầng 1 - Quầy 02',
    so_dien_thoai: '0905678901',
    dia_chi: 'Quầy H02 - Chợ Hàn, Đà Nẵng',
    danh_gia: 4.8,
    rating: 4.8,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 2,
    so_danh_gia: 52,
    monthly_tax: 500000,
    grid_row: 0,
    grid_col: 2,
    grid_floor: 1,
    ma_cho: 'DN01',
    ownerId: 'SELLER_001',
    hinh_anh: 'assets/img/shop_seller_2.png',
    ngay_dang_ky: '2023-05-12',
    cho: { ma_cho: 'DN01', ten_cho: 'Chợ Hàn', dia_chi: '119 Trần Phú, Hải Châu, Đà Nẵng' },
  },
  {
    id: 'GH06',
    ma_gian_hang: 'GH06',
    stall_code: 'M-08',
    ten_gian_hang: 'Vựa Trái Cây Nhiệt Đới',
    ownerName: 'Huỳnh Tấn Lộc',
    category: 'Trái cây tươi',
    vi_tri: 'Cổng Đông - Số 08',
    so_dien_thoai: '0906789012',
    dia_chi: 'Kiot M08 - Chợ Bắc Mỹ An, Đà Nẵng',
    danh_gia: 4.9,
    rating: 4.9,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 7,
    so_danh_gia: 71,
    monthly_tax: 450000,
    grid_row: 2,
    grid_col: 0,
    grid_floor: 1,
    ma_cho: 'DN02',
    ownerId: 'SELLER_001',
    hinh_anh: 'assets/img/ingredient_category_trai_cay-2bc751.png',
    ngay_dang_ky: '2023-08-01',
    cho: { ma_cho: 'DN02', ten_cho: 'Chợ Bắc Mỹ An', dia_chi: 'Ngũ Hành Sơn, Đà Nẵng' },
  },
];

const categories = [
  { id: 'CAT01', ma_nhom_nguyen_lieu: 'CAT01', category_id: 'CAT01', ten_nhom_nguyen_lieu: 'Thịt & Trứng tươi', category_name: 'Thịt & Trứng tươi', hinh_anh: 'assets/img/catalog/group-11.jpg', so_nguyen_lieu: 16 },
  { id: 'CAT02', ma_nhom_nguyen_lieu: 'CAT02', category_id: 'CAT02', ten_nhom_nguyen_lieu: 'Rau củ quả', category_name: 'Rau củ quả', hinh_anh: 'assets/img/catalog/group-12.jpg', so_nguyen_lieu: 18 },
  { id: 'CAT03', ma_nhom_nguyen_lieu: 'CAT03', category_id: 'CAT03', ten_nhom_nguyen_lieu: 'Hải sản tươi sống', category_name: 'Hải sản tươi sống', hinh_anh: 'assets/img/catalog/group-13.jpg', so_nguyen_lieu: 11 },
  { id: 'CAT04', ma_nhom_nguyen_lieu: 'CAT04', category_id: 'CAT04', ten_nhom_nguyen_lieu: 'Trái cây tươi', category_name: 'Trái cây tươi', hinh_anh: 'assets/img/catalog/group-14.jpg', so_nguyen_lieu: 7 },
  { id: 'CAT05', ma_nhom_nguyen_lieu: 'CAT05', category_id: 'CAT05', ten_nhom_nguyen_lieu: 'Gia vị & Đồ khô', category_name: 'Gia vị & Đồ khô', hinh_anh: 'assets/img/catalog/group-15.jpg', so_nguyen_lieu: 13 },
];

const dishCategories = [
  { id: 'DM01', ma_danh_muc_mon_an: 'DM01', ten_danh_muc_mon_an: 'Cơm & Xôi', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-01.jpg' },
  { id: 'DM02', ma_danh_muc_mon_an: 'DM02', ten_danh_muc_mon_an: 'Bún, Phở & Mì', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-02.jpg' },
  { id: 'DM03', ma_danh_muc_mon_an: 'DM03', ten_danh_muc_mon_an: 'Canh & Lẩu', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-03.jpg' },
  { id: 'DM04', ma_danh_muc_mon_an: 'DM04', ten_danh_muc_mon_an: 'Món Kho & Rim', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-04.jpg' },
  { id: 'DM05', ma_danh_muc_mon_an: 'DM05', ten_danh_muc_mon_an: 'Món Xào & Chiên', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-05.jpg' },
  { id: 'DM06', ma_danh_muc_mon_an: 'DM06', ten_danh_muc_mon_an: 'Món Nướng & Áp chảo', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-06.jpg' },
  { id: 'DM07', ma_danh_muc_mon_an: 'DM07', ten_danh_muc_mon_an: 'Món Luộc & Hấp', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-07.jpg' },
  { id: 'DM08', ma_danh_muc_mon_an: 'DM08', ten_danh_muc_mon_an: 'Gỏi & Salad', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-08.jpg' },
  { id: 'DM09', ma_danh_muc_mon_an: 'DM09', ten_danh_muc_mon_an: 'Món Chay thanh đạm', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-09.jpg' },
  { id: 'DM10', ma_danh_muc_mon_an: 'DM10', ten_danh_muc_mon_an: 'Cháo, Súp & Ăn sáng', so_mon_an: 4, hinh_anh: 'assets/img/catalog/group-10.jpg' },
];

const stallLookup = Object.fromEntries(stalls.map((s) => [s.ma_gian_hang, s]));

// 65 nguyên liệu — 100% ảnh độc nhất trong assets/img/catalog/
const ingredientSpecs = [
  // CAT01 - Thịt & Trứng tươi (16)
  { id: 'NL01', ten: 'Thịt ba chỉ bò Úc', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 240000, giaCuoi: 220000, stock: 50, img: 'assets/img/catalog/grocery-ba-bo.jpg' },
  { id: 'NL02', ten: 'Thịt heo ba rọi rút sườn', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 145000, giaCuoi: 138000, stock: 35, img: 'assets/img/catalog/grocery-heo-bung.jpg' },
  { id: 'NL09', ten: 'Ức gà phi lê tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 109000, giaCuoi: 98000, stock: 40, img: 'assets/img/catalog/pantry-06.jpg' },
  { id: 'NL10', ten: 'Đùi gà góc tư tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 85000, giaCuoi: 79000, stock: 35, img: 'assets/img/catalog/ingredient-03.webp' },
  { id: 'NL11', ten: 'Trứng gà ta sạch vỉ 10 quả', donVi: 'Vỉ', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 38000, giaCuoi: 36000, stock: 80, img: 'assets/img/catalog/ingredient-04.webp' },
  { id: 'NL12', ten: 'Thịt vịt xiêm làm sẵn', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 128000, giaCuoi: 119000, stock: 20, img: 'assets/img/catalog/grocery-vit.jpg' },
  { id: 'NL36', ten: 'Bắp bò hoa tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 225000, giaCuoi: 215000, stock: 28, img: 'assets/img/catalog/grocery-bo-bap.jpg' },
  { id: 'NL37', ten: 'Thăn bò nội mềm', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 295000, giaCuoi: 285000, stock: 18, img: 'assets/img/catalog/grocery-bo-than.jpg' },
  { id: 'NL38', ten: 'Sườn non heo tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 155000, giaCuoi: 148000, stock: 32, img: 'assets/img/catalog/pantry-08.jpg' },
  { id: 'NL39', ten: 'Thịt nạc vai heo', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 125000, giaCuoi: 119000, stock: 45, img: 'assets/img/catalog/grocery-heo-nac.jpg' },
  { id: 'NL40', ten: 'Thịt heo xay sạch', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 120000, giaCuoi: 116000, stock: 40, img: 'assets/img/catalog/grocery-heo-xay.jpg' },
  { id: 'NL41', ten: 'Giò heo khoanh tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 110000, giaCuoi: 105000, stock: 26, img: 'assets/img/catalog/grocery-heo-chan.jpg' },
  { id: 'NL42', ten: 'Gà ta nguyên con làm sạch', donVi: 'Con', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 210000, giaCuoi: 198000, stock: 15, img: 'assets/img/catalog/pantry-05.jpg' },
  { id: 'NL43', ten: 'Trứng cút tươi vỉ 20 quả', donVi: 'Vỉ', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 26000, giaCuoi: 24000, stock: 60, img: 'assets/img/catalog/grocery-trung-cut.jpg' },
  { id: 'NL44', ten: 'Chả lụa truyền thống', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 180000, giaCuoi: 172000, stock: 25, img: 'assets/img/catalog/grocery-cha-lua.jpg' },
  { id: 'NL45', ten: 'Lạp xưởng tươi Cần Đước', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 165000, giaCuoi: 159000, stock: 22, img: 'assets/img/catalog/grocery-lap-xuong.jpg' },

  // CAT02 - Rau củ quả (18)
  { id: 'NL03', ten: 'Rau muống hạt sạch', donVi: 'Bó', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 18000, giaCuoi: 16000, stock: 100, img: 'assets/img/catalog/ingredient-05.webp' },
  { id: 'NL04', ten: 'Cà chua bi Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 36000, giaCuoi: 34000, stock: 60, img: 'assets/img/catalog/pantry-10.jpg' },
  { id: 'NL13', ten: 'Cà rốt Đà Lạt tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 32000, giaCuoi: 29000, stock: 70, img: 'assets/img/catalog/pantry-11.jpg' },
  { id: 'NL14', ten: 'Khoai tây vàng Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 33000, giaCuoi: 31000, stock: 65, img: 'assets/img/catalog/grocery-khoai-tay.jpg' },
  { id: 'NL15', ten: 'Bông cải xanh Súp lơ', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 48000, giaCuoi: 45000, stock: 45, img: 'assets/img/catalog/pantry-17.jpg' },
  { id: 'NL16', ten: 'Hành tây củ tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 28000, giaCuoi: 26000, stock: 80, img: 'assets/img/catalog/pantry-24.jpg' },
  { id: 'NL17', ten: 'Nấm rơm & nấm hương tươi', donVi: 'Hộp', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 65000, giaCuoi: 62000, stock: 40, img: 'assets/img/catalog/grocery-nam-rom.jpg' },
  { id: 'NL18', ten: 'Dưa leo baby sạch', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 25000, giaCuoi: 24000, stock: 75, img: 'assets/img/catalog/ingredient-08.webp' },
  { id: 'NL19', ten: 'Bắp cải trắng Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 24000, giaCuoi: 22000, stock: 90, img: 'assets/img/catalog/grocery-bap-cai.jpg' },
  { id: 'NL20', ten: 'Bí đỏ hồ lô tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 26000, giaCuoi: 25000, stock: 55, img: 'assets/img/catalog/grocery-bi-do.jpg' },
  { id: 'NL46', ten: 'Khoai lang mật Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 30000, giaCuoi: 28000, stock: 60, img: 'assets/img/catalog/grocery-khoai-lang.jpg' },
  { id: 'NL47', ten: 'Bí xanh tươi sạch', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 28000, giaCuoi: 27000, stock: 50, img: 'assets/img/catalog/grocery-bi-xanh.jpg' },
  { id: 'NL48', ten: 'Khổ qua tươi sạch', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 40000, giaCuoi: 38000, stock: 40, img: 'assets/img/catalog/grocery-kho-qua.jpg' },
  { id: 'NL49', ten: 'Cà tím dài tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 36000, giaCuoi: 34000, stock: 45, img: 'assets/img/catalog/pantry-12.jpg' },
  { id: 'NL50', ten: 'Đậu bắp non tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 42000, giaCuoi: 39000, stock: 35, img: 'assets/img/catalog/grocery-dau-bap.jpg' },
  { id: 'NL51', ten: 'Đậu que sạch Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 48000, giaCuoi: 45000, stock: 40, img: 'assets/img/catalog/grocery-dau-que.jpg' },
  { id: 'NL52', ten: 'Rau mồng tơi hữu cơ', donVi: 'Bó', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 15000, giaCuoi: 14000, stock: 80, img: 'assets/img/catalog/grocery-mong-toi.jpg' },
  { id: 'NL53', ten: 'Hành lá & ngò rí tươi', donVi: 'Bó', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 12000, giaCuoi: 10000, stock: 110, img: 'assets/img/catalog/grocery-hanh-la.jpg' },

  // CAT03 - Hải sản tươi sống (11)
  { id: 'NL05', ten: 'Tôm sú sống tự nhiên', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 250000, giaCuoi: 237500, stock: 25, img: 'assets/img/catalog/grocery-nl05.jpg' },
  { id: 'NL06', ten: 'Cá hồi Na Uy phi lê', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 380000, giaCuoi: 365000, stock: 15, img: 'assets/img/catalog/ingredient-10.webp' },
  { id: 'NL21', ten: 'Mực ống tươi Phan Thiết', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 240000, giaCuoi: 230000, stock: 22, img: 'assets/img/catalog/ingredient-12.webp' },
  { id: 'NL22', ten: 'Cá thu tươi cắt khúc', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 210000, giaCuoi: 198000, stock: 30, img: 'assets/img/catalog/ingredient-11.webp' },
  { id: 'NL23', ten: 'Nghêu lụa sống sạch cát', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 65000, giaCuoi: 59000, stock: 45, img: 'assets/img/catalog/pantry-16.jpg' },
  { id: 'NL24', ten: 'Cá ngừ đại dương phi lê', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 195000, giaCuoi: 185000, stock: 20, img: 'assets/img/catalog/grocery-ca-ngu.jpg' },
  { id: 'NL54', ten: 'Tôm thẻ chân trắng tươi', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 185000, giaCuoi: 175000, stock: 35, img: 'assets/img/catalog/pantry-14.jpg' },
  { id: 'NL55', ten: 'Cá lóc đồng làm sạch', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 115000, giaCuoi: 109000, stock: 28, img: 'assets/img/catalog/pantry-13.jpg' },
  { id: 'NL56', ten: 'Cá basa cắt khúc tươi', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 75000, giaCuoi: 69000, stock: 40, img: 'assets/img/catalog/grocery-ca-basa.jpg' },
  { id: 'NL57', ten: 'Chả cá thác lác nguyên chất', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 195000, giaCuoi: 189000, stock: 20, img: 'assets/img/catalog/grocery-cha-ca.jpg' },
  { id: 'NL58', ten: 'Cua biển thịt Cà Mau', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 360000, giaCuoi: 345000, stock: 12, img: 'assets/img/catalog/grocery-cua.jpg' },

  // CAT04 - Trái cây tươi (7)
  { id: 'NL07', ten: 'Xoài cát Hòa Lộc', donVi: 'Kg', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 80000, giaCuoi: 75000, stock: 40, img: 'assets/img/catalog/ingredient-13.webp' },
  { id: 'NL25', ten: 'Bơ sáp Đắk Lắk', donVi: 'Kg', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 65000, giaCuoi: 59000, stock: 35, img: 'assets/img/catalog/pantry-28.jpg' },
  { id: 'NL26', ten: 'Cam sành Vĩnh Long', donVi: 'Kg', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 35000, giaCuoi: 32000, stock: 60, img: 'assets/img/catalog/grocery-cam.jpg' },
  { id: 'NL27', ten: 'Chuối sứ chín cây', donVi: 'Nải', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 24000, giaCuoi: 22000, stock: 50, img: 'assets/img/catalog/grocery-chuoi.jpg' },
  { id: 'NL28', ten: 'Táo giòn nhập khẩu', donVi: 'Kg', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 78000, giaCuoi: 74000, stock: 40, img: 'assets/img/catalog/grocery-tao.jpg' },
  { id: 'NL59', ten: 'Dứa mật chín ngọt', donVi: 'Quả', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 25000, giaCuoi: 22000, stock: 45, img: 'assets/img/catalog/ingredient-14.webp' },
  { id: 'NL60', ten: 'Chanh tươi không hạt', donVi: 'Kg', stallId: 'GH06', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 32000, giaCuoi: 29000, stock: 65, img: 'assets/img/catalog/ingredient-15.webp' },

  // CAT05 - Gia vị & Đồ khô (13)
  { id: 'NL08', ten: 'Nước mắm Phú Quốc 35 độ', donVi: 'Chai', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 48000, giaCuoi: 45000, stock: 60, img: 'assets/img/catalog/ingredient-16.webp' },
  { id: 'NL29', ten: 'Tỏi Lý Sơn nguyên củ', donVi: 'Gói', stallId: 'GH05', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 55000, giaCuoi: 52000, stock: 70, img: 'assets/img/catalog/pantry-22.jpg' },
  { id: 'NL30', ten: 'Ớt hiểm đỏ tươi', donVi: 'Gói', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 15000, giaCuoi: 14000, stock: 90, img: 'assets/img/catalog/grocery-ot.jpg' },
  { id: 'NL31', ten: 'Gừng tươi nguyên củ', donVi: 'Gói', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 20000, giaCuoi: 18000, stock: 80, img: 'assets/img/catalog/pantry-21.jpg' },
  { id: 'NL32', ten: 'Đậu hũ non tươi sạch', donVi: 'Hộp', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 12000, giaCuoi: 11000, stock: 100, img: 'assets/img/catalog/grocery-dau-hu-non.jpg' },
  { id: 'NL33', ten: 'Sả cây tươi sạch', donVi: 'Bó', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 14000, giaCuoi: 12000, stock: 85, img: 'assets/img/catalog/pantry-23.jpg' },
  { id: 'NL34', ten: 'Dầu hào đậm đặc', donVi: 'Chai', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 32000, giaCuoi: 30000, stock: 55, img: 'assets/img/catalog/grocery-dau-hao.jpg' },
  { id: 'NL35', ten: 'Tiêu đen Phú Quốc nguyên hạt', donVi: 'Lọ', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 48000, giaCuoi: 45000, stock: 50, img: 'assets/img/catalog/grocery-tieu.jpg' },
  { id: 'NL61', ten: 'Gạo ST25 thơm dẻo', donVi: 'Kg', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 38000, giaCuoi: 35000, stock: 120, img: 'assets/img/catalog/pantry-01.jpg' },
  { id: 'NL62', ten: 'Bánh phở tươi truyền thống', donVi: 'Kg', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 25000, giaCuoi: 22000, stock: 60, img: 'assets/img/catalog/pantry-02.jpg' },
  { id: 'NL63', ten: 'Bún tươi sợi nhỏ', donVi: 'Kg', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 22000, giaCuoi: 20000, stock: 70, img: 'assets/img/catalog/pantry-03.jpg' },
  { id: 'NL64', ten: 'Mật ong hoa nhãn nguyên chất', donVi: 'Chai', stallId: 'GH05', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 120000, giaCuoi: 110000, stock: 30, img: 'assets/img/catalog/grocery-mat-ong.jpg' },
  { id: 'NL65', ten: 'Me chua chín nấu canh', donVi: 'Gói', stallId: 'GH04', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 18000, giaCuoi: 16000, stock: 75, img: 'assets/img/catalog/grocery-me.jpg' },
];

const ingredients = ingredientSpecs.map((item) => {
  const st = stallLookup[item.stallId] || stalls[0];
  return {
    id: item.id,
    ma_nguyen_lieu: item.id,
    ten_nguyen_lieu: item.ten,
    don_vi: item.donVi,
    ma_gian_hang: st.ma_gian_hang,
    stall_id: st.ma_gian_hang,
    categoryId: item.catId,
    category_id: item.catId,
    ma_nhom_nguyen_lieu: item.catId,
    ten_nhom_nguyen_lieu: item.catName,
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: item.giaGoc,
    gia_cuoi: item.giaCuoi,
    so_luong_ban: item.stock,
    ngay_cap_nhat: '2026-12-10',
    hinh_anh: item.img,
    sellers: [
      {
        ma_gian_hang: st.ma_gian_hang,
        ten_gian_hang: st.ten_gian_hang,
        vi_tri: st.vi_tri,
        ma_cho: st.ma_cho,
        gia_goc: item.giaGoc,
        gia_cuoi: item.giaCuoi,
        so_luong_ban: item.stock,
        don_vi_ban: item.donVi,
        tinh_trang: st.tinh_trang,
        hinh_anh: st.hinh_anh,
      },
    ],
  };
});

const ingredientLookup = Object.fromEntries(ingredients.map((i) => [i.id, i]));
const dishCatLookup = Object.fromEntries(dishCategories.map((c) => [c.ma_danh_muc_mon_an, c]));

function dishRecipe(spec) {
  const cat = dishCatLookup[spec.catId] || dishCategories[0];
  const nguyenLieu = spec.items.map(([id, dinhLuong, donVi]) => {
    const ing = ingredientLookup[id] || ingredients[0];
    const st = stallLookup[ing.ma_gian_hang] || stalls[0];
    return {
      ma_nguyen_lieu: ing.id,
      ten_nguyen_lieu: ing.ten_nguyen_lieu,
      so_luong: Number(dinhLuong) || 1,
      dinh_luong: String(dinhLuong),
      don_vi: donVi || ing.don_vi,
      don_vi_goc: donVi || ing.don_vi,
      hinh_anh: ing.hinh_anh,
      gia: ing.gia_cuoi,
      gia_cuoi: ing.gia_cuoi,
      don_vi_ban: ing.don_vi,
      so_gian_hang: 1,
      gian_hang: [
        {
          ma_gian_hang: st.ma_gian_hang,
          ten_gian_hang: st.ten_gian_hang,
          ma_cho: st.ma_cho,
          tinh_trang: st.tinh_trang,
        },
      ],
    };
  });

  return {
    id: spec.id,
    ma_mon_an: spec.id,
    ten_mon_an: spec.name,
    hinh_anh: spec.img,
    danh_muc: [
      {
        ma_danh_muc_mon_an: cat.ma_danh_muc_mon_an,
        ten_danh_muc_mon_an: cat.ten_danh_muc_mon_an,
      },
    ],
    khoang_thoi_gian: spec.minutes,
    do_kho: spec.difficulty,
    khau_phan_tieu_chuan: spec.servings,
    calories: spec.calories,
    so_che: spec.prep,
    cach_thuc_hien: spec.steps,
    cach_dung: spec.servingNote,
    nguyen_lieu_ids: spec.items.map(([id]) => id),
    nguyen_lieu: nguyenLieu,
  };
}

// 40 món ăn Việt thuộc 10 danh mục (mỗi món 1 ảnh duy nhất + bước nấu đánh số chi tiết)
const dishes = [
  // DM01: Cơm & Xôi (4)
  dishRecipe({
    id: 'MA01', catId: 'DM01', name: 'Cơm tấm sườn nướng mật ong', img: 'assets/img/catalog/recipe-com-tam-suon.jpg',
    minutes: 45, difficulty: 'Trung bình', servings: 3, calories: 620,
    prep: 'Sườn non rửa muối thấm khô; hành lá thái nhỏ; dưa leo và cà chua cắt lát.',
    steps: 'Bước 1: Ướp sườn với mật ong, nước mắm, tỏi băm và tiêu đen 30 phút.\nBước 2: Nướng sườn ở 190°C khoảng 25 phút, phết mật ong cho vàng bóng.\nBước 3: Nấu cơm gạo ST25 dẻo thơm, làm mỡ hành.\nBước 4: Xếp sườn lên cơm, chan mỡ hành và dọn cùng đồ chua.',
    servingNote: 'Dùng nóng kèm nước mắm chua ngọt tỏi ớt.',
    items: [['NL38', '550', 'g'], ['NL64', '30', 'ml'], ['NL61', '450', 'g'], ['NL18', '150', 'g'], ['NL04', '100', 'g'], ['NL08', '30', 'ml']],
  }),
  dishRecipe({
    id: 'MA02', catId: 'DM01', name: 'Cơm gà Hội An vàng ươm', img: 'assets/img/catalog/food-07.jpg',
    minutes: 55, difficulty: 'Trung bình', servings: 4, calories: 540,
    prep: 'Gà ta xát muối gừng rửa sạch; hành tây thái mỏng ngâm nước đá cho giòn.',
    steps: 'Bước 1: Luộc gà cùng gừng đập dập trên lửa nhỏ 25 phút rồi vớt ra ngâm nước nguội.\nBước 2: Vo gạo ST25, dùng nước luộc gà nấu cơm vàng thơm.\nBước 3: Xé thịt gà trộn cùng hành tây, chanh tươi, tiêu và nước mắm.\nBước 4: Ép cơm ra đĩa, xếp gà trộn lên trên.',
    servingNote: 'Ăn nóng kèm nước mắm gừng và rau thơm.',
    items: [['NL42', '1', 'Con'], ['NL61', '500', 'g'], ['NL16', '150', 'g'], ['NL60', '100', 'g'], ['NL31', '30', 'g'], ['NL08', '25', 'ml']],
  }),
  dishRecipe({
    id: 'MA03', catId: 'DM01', name: 'Cơm chiên Dương Châu lạp xưởng', img: 'assets/img/catalog/food-08.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 3, calories: 560,
    prep: 'Cà rốt, đậu que và lạp xưởng cắt hạt lựu; đánh tan 2 quả trứng gà; cơm nấu để nguội.',
    steps: 'Bước 1: Áp chảo lạp xưởng rồi cho cà rốt, đậu que vào xào chín tới.\nBước 2: Phi thơm tỏi, đổ trứng vào đảo tơi với cơm trên lửa lớn.\nBước 3: Trút lạp xưởng và rau củ vào đảo đều 3 phút, nêm tiêu và hành lá.\nBước 4: Múc ra đĩa khi hạt cơm săn tơi.',
    servingNote: 'Dùng nóng kèm dưa leo và tương ớt.',
    items: [['NL61', '400', 'g'], ['NL45', '150', 'g'], ['NL11', '1', 'Vỉ'], ['NL13', '120', 'g'], ['NL51', '100', 'g'], ['NL53', '1', 'Bó']],
  }),
  dishRecipe({
    id: 'MA04', catId: 'DM01', name: 'Cơm bò lúc lắc sốt tiêu đen', img: 'assets/img/catalog/recipe-com-bo-sot-tieu.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 2, calories: 530,
    prep: 'Thăn bò cắt khối vuông 2cm ướp dầu hào, tiêu đen và tỏi; hành tây cắt múi cau.',
    steps: 'Bước 1: Nấu cơm gạo ST25 nóng dẻo.\nBước 2: Đun nóng chảo với ít dầu, xào nhanh thịt bò trên lửa lớn 2 phút cho săn mặt.\nBước 3: Cho hành tây và cà chua bi vào đảo cùng sốt tiêu đen 1 phút.\nBước 4: Dọn bò lúc lắc cạnh cơm nóng.',
    servingNote: 'Thưởng thức ngay khi thịt bò còn mọng nước.',
    items: [['NL37', '350', 'g'], ['NL61', '300', 'g'], ['NL16', '120', 'g'], ['NL34', '25', 'ml'], ['NL35', '10', 'g']],
  }),

  // DM02: Bún, Phở & Mì (4)
  dishRecipe({
    id: 'MA05', catId: 'DM02', name: 'Phở bò tái nạm truyền thống', img: 'assets/img/catalog/recipe-pho-bo-tai.jpg',
    minutes: 60, difficulty: 'Trung bình', servings: 4, calories: 520,
    prep: 'Bắp bò luộc chín thái lát; ba chỉ bò thái mỏng; gừng và hành tây nướng thơm.',
    steps: 'Bước 1: Ninh nước dùng với bắp bò, gừng nướng và hành tây trong 45 phút.\nBước 2: Nêm nước dùng bằng nước mắm Phú Quốc cho thanh ngọt.\nBước 3: Chần bánh phở tươi vào tô, xếp thịt bò tái và nạm lên trên.\nBước 4: Chan nước dùng thật sôi, thêm hành lá và ngò rí.',
    servingNote: 'Dùng nóng kèm chanh tươi và ớt hiểm.',
    items: [['NL01', '300', 'g'], ['NL36', '300', 'g'], ['NL62', '700', 'g'], ['NL16', '150', 'g'], ['NL31', '40', 'g'], ['NL08', '30', 'ml']],
  }),
  dishRecipe({
    id: 'MA06', catId: 'DM02', name: 'Phở gà ta nước dùng thanh ngọt', img: 'assets/img/catalog/food-01.jpg',
    minutes: 55, difficulty: 'Trung bình', servings: 4, calories: 470,
    prep: 'Gà ta rửa sạch; gừng nướng thơm; hành lá cắt khúc.',
    steps: 'Bước 1: Luộc gà cùng gừng và hành tây ở lửa nhỏ 25 phút rồi vớt gà ra để nguội, xé miếng.\nBước 2: Lọc trong nước luộc gà, nêm nước mắm vừa miệng.\nBước 3: Chần bánh phở tươi cho vào tô, xếp thịt gà và hành lá.\nBước 4: Chan nước dùng nóng hổi.',
    servingNote: 'Ăn kèm chanh tươi, ớt lát và tiêu xay.',
    items: [['NL42', '1', 'Con'], ['NL62', '700', 'g'], ['NL31', '40', 'g'], ['NL16', '150', 'g'], ['NL53', '1', 'Bó'], ['NL60', '100', 'g']],
  }),
  dishRecipe({
    id: 'MA07', catId: 'DM02', name: 'Bún riêu cua đậu hũ cà chua', img: 'assets/img/catalog/food-02.jpg',
    minutes: 45, difficulty: 'Trung bình', servings: 4, calories: 450,
    prep: 'Cà chua bổ múi cau; đậu hũ cắt miếng chiên vàng; chả lụa thái lát.',
    steps: 'Bước 1: Xào cà chua với tỏi băm để tạo màu đỏ đẹp.\nBước 2: Nấu nước dùng xương heo hoặc cua biển, cho gạch cua và đậu hũ vào đun sôi nhẹ.\nBước 3: Nêm nước mắm và chút me chua cho vị thanh.\nBước 4: Trụng bún tươi, xếp chả lụa, đậu hũ và chan nước riêu.',
    servingNote: 'Dùng nóng với rau muống chẻ và ớt chưng.',
    items: [['NL58', '400', 'g'], ['NL63', '800', 'g'], ['NL04', '250', 'g'], ['NL32', '2', 'Hộp'], ['NL44', '150', 'g'], ['NL03', '1', 'Bó']],
  }),
  dishRecipe({
    id: 'MA08', catId: 'DM02', name: 'Bún măng vịt gừng sả', img: 'assets/img/catalog/recipe-bun-mang-vit.jpg',
    minutes: 55, difficulty: 'Trung bình', servings: 4, calories: 490,
    prep: 'Thịt vịt xát gừng muối khử mùi rồi rửa sạch.',
    steps: 'Bước 1: Luộc vịt chín mềm với gừng và sả đập dập trong 30 phút.\nBước 2: Vớt vịt ra để ráo, chặt miếng vừa ăn.\nBước 3: Nêm lại nồi nước dùng với nước mắm và hành lá.\nBước 4: Trụng bún tươi ra tô, chan nước dùng nóng.',
    servingNote: 'Chấm thịt vịt với nước mắm gừng giã nhuyễn.',
    items: [['NL12', '1', 'Kg'], ['NL63', '700', 'g'], ['NL31', '50', 'g'], ['NL33', '1', 'Bó'], ['NL53', '1', 'Bó'], ['NL08', '30', 'ml']],
  }),

  // DM03: Canh & Lẩu (4)
  dishRecipe({
    id: 'MA09', catId: 'DM03', name: 'Canh chua tôm nấu cà chua dứa', img: 'assets/img/catalog/recipe-canh-chua-tom.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 3, calories: 270,
    prep: 'Tôm sú lột vỏ rút chỉ; cà chua bổ múi cau; dứa và đậu bắp thái lát xéo.',
    steps: 'Bước 1: Phi thơm tỏi, xào sơ cà chua lấy màu rồi thêm nước lọc.\nBước 2: Dầm me chua lọc lấy nước cốt cho vào nồi đun sôi.\nBước 3: Thả tôm, dứa và đậu bắp vào nấu chín khoảng 4 phút.\nBước 4: Nêm nước mắm vừa ăn và rắc hành ngò.',
    servingNote: 'Dùng nóng với cơm trắng hoặc bún tươi.',
    items: [['NL05', '350', 'g'], ['NL04', '200', 'g'], ['NL50', '150', 'g'], ['NL59', '1', 'Quả'], ['NL65', '30', 'g'], ['NL08', '20', 'ml']],
  }),
  dishRecipe({
    id: 'MA10', catId: 'DM03', name: 'Canh chua cá lóc Nam Bộ', img: 'assets/img/catalog/food-18.jpg',
    minutes: 30, difficulty: 'Dễ', servings: 4, calories: 310,
    prep: 'Cá lóc cắt khoanh vừa ăn, rửa nước muối; dứa, cà chua và đậu bắp thái miếng.',
    steps: 'Bước 1: Đun sôi nước dùng cùng nước cốt me chua.\nBước 2: Cho cá lóc vào nấu lửa vừa 10 phút cho chín tới, không đảo mạnh.\nBước 3: Thêm cà chua, dứa và đậu bắp nấu thêm 3 phút.\nBước 4: Nêm nước mắm và rắc hành ngò, ớt lát.',
    servingNote: 'Chấm cá với nước mắm ớt nguyên chất.',
    items: [['NL55', '600', 'g'], ['NL04', '200', 'g'], ['NL50', '150', 'g'], ['NL59', '1', 'Quả'], ['NL65', '35', 'g']],
  }),
  dishRecipe({
    id: 'MA11', catId: 'DM03', name: 'Canh khổ qua nhồi thịt cá thác lác', img: 'assets/img/catalog/food-17.jpg',
    minutes: 40, difficulty: 'Trung bình', servings: 4, calories: 340,
    prep: 'Khổ qua cắt khúc bỏ ruột; trộn thịt heo xay với chả cá thác lác, tiêu và hành lá.',
    steps: 'Bước 1: Nhồi nhân thịt cá vào từng khúc khổ qua thật chặt.\nBước 2: Đun sôi 1.2 lít nước, thả khổ qua vào nấu lửa vừa 25 phút.\nBước 3: Vớt bọt thường xuyên để nước canh trong và ngọt.\nBước 4: Nêm gia vị vừa ăn, rắc tiêu và hành ngò.',
    servingNote: 'Ăn nóng giải nhiệt cùng cơm trắng.',
    items: [['NL48', '500', 'g'], ['NL40', '200', 'g'], ['NL57', '150', 'g'], ['NL53', '1', 'Bó'], ['NL35', '5', 'g']],
  }),
  dishRecipe({
    id: 'MA12', catId: 'DM03', name: 'Lẩu Thái hải sản chua cay', img: 'assets/img/catalog/food-13.jpg',
    minutes: 40, difficulty: 'Trung bình', servings: 4, calories: 480,
    prep: 'Tôm, mực, nghêu rửa sạch; sả đập dập; nấm rơm bổ đôi; rau muống nhặt khúc.',
    steps: 'Bước 1: Phi thơm sả, tỏi và ớt hiểm rồi xào cà chua cho dậy màu.\nBước 2: Đổ nước dùng đun sôi, nêm nước cốt me và nước mắm cho vị chua cay.\nBước 3: Nhúng hải sản, nấm và rau muống khi nước lẩu sôi.\nBước 4: Dùng kèm bún tươi.',
    servingNote: 'Thích hợp cho bữa sum họp gia đình cuối tuần.',
    items: [['NL05', '350', 'g'], ['NL21', '300', 'g'], ['NL23', '500', 'g'], ['NL33', '1', 'Bó'], ['NL17', '1', 'Hộp'], ['NL63', '600', 'g']],
  }),

  // DM04: Món Kho & Rim (4)
  dishRecipe({
    id: 'MA13', catId: 'DM04', name: 'Thịt kho tàu trứng cút nước dừa', img: 'assets/img/catalog/food-11.jpg',
    minutes: 50, difficulty: 'Dễ', servings: 4, calories: 510,
    prep: 'Thịt ba rọi cắt miếng vuông 3cm ướp nước mắm, tỏi; trứng cút luộc bóc vỏ.',
    steps: 'Bước 1: Thắng nước màu vàng cánh gián rồi đảo thịt cho săn lại.\nBước 2: Thêm nước ngập mặt thịt, đun sôi rồi hạ lửa nhỏ kho 25 phút.\nBước 3: Thả trứng cút vào kho tiếp 15 phút cho thấm gia vị.\nBước 4: Rắc tiêu đen trước khi tắt bếp.',
    servingNote: 'Ăn nóng kèm dưa cải hoặc dưa leo.',
    items: [['NL02', '600', 'g'], ['NL43', '1', 'Vỉ'], ['NL08', '40', 'ml'], ['NL29', '20', 'g'], ['NL35', '5', 'g']],
  }),
  dishRecipe({
    id: 'MA14', catId: 'DM04', name: 'Thịt ba rọi kho tiêu ăn rau luộc', img: 'assets/img/catalog/dish-09.webp',
    minutes: 35, difficulty: 'Dễ', servings: 3, calories: 460,
    prep: 'Thịt ba rọi thái lát dày vừa ăn, ướp nước mắm, tỏi băm và tiêu đen 20 phút.',
    steps: 'Bước 1: Thắng nước màu và xào săn thịt ba rọi.\nBước 2: Chế ít nước lọc kho lửa nhỏ đến khi nước sánh kẹo.\nBước 3: Luộc chín tới rau muống với chút muối để giữ màu xanh.\nBước 4: Rắc thêm tiêu lên thịt kho và dọn cơm.',
    servingNote: 'Món cơm gia đình đậm đà, dễ nấu.',
    items: [['NL02', '500', 'g'], ['NL03', '1', 'Bó'], ['NL08', '35', 'ml'], ['NL35', '10', 'g'], ['NL29', '15', 'g']],
  }),
  dishRecipe({
    id: 'MA15', catId: 'DM04', name: 'Cá lóc kho tộ tiêu đen', img: 'assets/img/catalog/food-12.jpg',
    minutes: 35, difficulty: 'Dễ', servings: 3, calories: 380,
    prep: 'Cá lóc cắt khúc rửa muối cho hết nhớt, ướp nước mắm, tiêu và hành tỏi 20 phút.',
    steps: 'Bước 1: Phi thơm tỏi trong nồi đất, xếp cá vào.\nBước 2: Kho lửa nhỏ đến khi thịt cá săn chắc và nước sốt sệt lại.\nBước 3: Thêm ớt hiểm và hành lá thái nhỏ.\nBước 4: Tắt bếp, rắc tiêu đen thơm nồng.',
    servingNote: 'Dùng nóng với cơm gạo ST25.',
    items: [['NL55', '550', 'g'], ['NL08', '35', 'ml'], ['NL35', '10', 'g'], ['NL30', '10', 'g'], ['NL53', '1', 'Bó']],
  }),
  dishRecipe({
    id: 'MA16', catId: 'DM04', name: 'Gà kho gừng sả đậm vị', img: 'assets/img/catalog/recipe-ga-kho-gung.jpg',
    minutes: 35, difficulty: 'Dễ', servings: 3, calories: 420,
    prep: 'Đùi gà chặt miếng vừa ăn; gừng thái sợi; sả băm nhuyễn.',
    steps: 'Bước 1: Ướp gà với gừng, sả, nước mắm và dầu hào 15 phút.\nBước 2: Xào thịt gà trên lửa vừa cho săn bề mặt.\nBước 3: Thêm ít nước, kho liu riu 20 phút đến khi sốt sệt bám đều miếng gà.\nBước 4: Thêm ớt và hành lá.',
    servingNote: 'Ăn nóng cùng cơm trắng trong ngày mưa.',
    items: [['NL10', '600', 'g'], ['NL31', '40', 'g'], ['NL33', '1', 'Bó'], ['NL08', '25', 'ml'], ['NL34', '15', 'ml']],
  }),

  // DM05: Món Xào & Chiên (4)
  dishRecipe({
    id: 'MA17', catId: 'DM05', name: 'Thịt bò xào bông cải xanh', img: 'assets/img/catalog/food-27.jpg',
    minutes: 20, difficulty: 'Dễ', servings: 2, calories: 360,
    prep: 'Thăn bò thái mỏng ướp dầu hào và tỏi; bông cải xanh tách nhỏ chần sơ 1 phút.',
    steps: 'Bước 1: Phi thơm tỏi, xào nhanh thịt bò trên lửa lớn 2 phút rồi trút ra đĩa.\nBước 2: Cho bông cải xanh và cà rốt vào xào nhanh với dầu hào.\nBước 3: Trút thịt bò trở lại chảo đảo đều 30 giây.\nBước 4: Rắc tiêu đen và dọn ra đĩa.',
    servingNote: 'Dùng nóng ngay để thịt bò mềm ngọt.',
    items: [['NL37', '300', 'g'], ['NL15', '300', 'g'], ['NL13', '100', 'g'], ['NL34', '20', 'ml'], ['NL29', '15', 'g']],
  }),
  dishRecipe({
    id: 'MA18', catId: 'DM05', name: 'Mực ống xào dứa hành tây', img: 'assets/img/catalog/recipe-muc-xao-dua.jpg',
    minutes: 20, difficulty: 'Dễ', servings: 3, calories: 310,
    prep: 'Mực ống làm sạch khứa vảy rồng; dứa và hành tây cắt miếng vừa ăn.',
    steps: 'Bước 1: Chần sơ mực với gừng 30 giây cho ráo nước.\nBước 2: Phi tỏi thơm, xào mực trên lửa lớn 2 phút.\nBước 3: Thêm dứa, hành tây và dầu hào đảo đều 2 phút.\nBước 4: Rắc hành lá, ngò rí và tiêu.',
    servingNote: 'Không xào quá lâu để mực giữ độ giòn.',
    items: [['NL21', '450', 'g'], ['NL59', '1', 'Quả'], ['NL16', '150', 'g'], ['NL34', '20', 'ml'], ['NL31', '15', 'g']],
  }),
  dishRecipe({
    id: 'MA19', catId: 'DM05', name: 'Rau muống xào tỏi xanh giòn', img: 'assets/img/catalog/dish-11.webp',
    minutes: 12, difficulty: 'Dễ', servings: 2, calories: 140,
    prep: 'Rau muống nhặt bỏ lá già, rửa sạch; tỏi Lý Sơn bóc vỏ đập dập.',
    steps: 'Bước 1: Chần rau muống qua nước sôi có chút muối 40 giây rồi ngâm nước lạnh.\nBước 2: Đun nóng chảo dầu, phi thơm một nửa lượng tỏi.\nBước 3: Cho rau vào đảo nhanh trên lửa lớn với dầu hào.\nBước 4: Thêm phần tỏi còn lại đảo 20 giây rồi tắt bếp.',
    servingNote: 'Món rau xanh giòn không thể thiếu trong bữa cơm Việt.',
    items: [['NL03', '2', 'Bó'], ['NL29', '30', 'g'], ['NL34', '15', 'ml']],
  }),
  dishRecipe({
    id: 'MA20', catId: 'DM05', name: 'Gà chiên nước mắm tỏi ớt', img: 'assets/img/catalog/recipe-ga-chien-nuoc-mam.jpg',
    minutes: 35, difficulty: 'Dễ', servings: 3, calories: 490,
    prep: 'Đùi gà khứa nhẹ cho thấm vị; pha sốt nước mắm, mật ong và tỏi ớt băm.',
    steps: 'Bước 1: Chiên vàng giòn các miếng gà trên lửa vừa rồi vớt ra giấy thấm dầu.\nBước 2: Phi thơm tỏi ớt, đổ hỗn hợp nước mắm mật ong vào đun sệt.\nBước 3: Cho gà vào đảo đều cho sốt bám bóng bên ngoài.\nBước 4: Bày ra đĩa cùng dưa leo.',
    servingNote: 'Dùng nóng khi lớp da gà còn giòn rụm.',
    items: [['NL10', '600', 'g'], ['NL08', '30', 'ml'], ['NL64', '20', 'ml'], ['NL29', '20', 'g'], ['NL30', '10', 'g']],
  }),

  // DM06: Món Nướng & Áp chảo (4)
  dishRecipe({
    id: 'MA21', catId: 'DM06', name: 'Sườn nướng mật ong sốt BBQ', img: 'assets/img/catalog/food-22.jpg',
    minutes: 45, difficulty: 'Trung bình', servings: 3, calories: 560,
    prep: 'Sườn non rửa sạch thấm khô, ướp mật ong, dầu hào, tỏi và tiêu.',
    steps: 'Bước 1: Ướp sườn ít nhất 30 phút cho ngấm sâu gia vị.\nBước 2: Làm nóng lò nướng hoặc nồi chiên không dầu ở 185°C.\nBước 3: Nướng 20 phút, lật mặt phết thêm mật ong nướng tiếp 10 phút.\nBước 4: Cắt miếng vừa ăn và thưởng thức.',
    servingNote: 'Ăn kèm salad hoặc cơm trắng.',
    items: [['NL38', '600', 'g'], ['NL64', '35', 'ml'], ['NL34', '20', 'ml'], ['NL29', '15', 'g']],
  }),
  dishRecipe({
    id: 'MA22', catId: 'DM06', name: 'Cá hồi áp chảo sốt chanh', img: 'assets/img/catalog/recipe-com-ca-hoi-ap-chao.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 2, calories: 440,
    prep: 'Cá hồi thấm khô rắc muối tiêu; bông cải xanh tách nhánh nhỏ hấp sơ.',
    steps: 'Bước 1: Áp chảo mặt da cá hồi trước 3 phút cho giòn.\nBước 2: Lật mặt còn lại áp chảo thêm 2–3 phút.\nBước 3: Pha sốt chanh mật ong nhẹ chan đều lên cá.\nBước 4: Dọn kèm bông cải xanh hấp và cơm gạo ST25.',
    servingNote: 'Giàu Omega-3, phù hợp bữa ăn lành mạnh.',
    items: [['NL06', '350', 'g'], ['NL15', '250', 'g'], ['NL60', '100', 'g'], ['NL64', '15', 'ml']],
  }),
  dishRecipe({
    id: 'MA23', catId: 'DM06', name: 'Thịt bò nướng lá lốt sả thơm', img: 'assets/img/catalog/recipe-bo-nuong-la-lot.jpg',
    minutes: 35, difficulty: 'Trung bình', servings: 3, calories: 420,
    prep: 'Thăn bò băm hoặc xay nhuyễn trộn cùng sả, tỏi, nước mắm và tiêu.',
    steps: 'Bước 1: Ướp thịt bò với gia vị 15 phút.\nBước 2: Cuộn nhân thịt bò thành từng cuốn nhỏ vừa ăn.\nBước 3: Nướng trên than hoặc nồi chiên không dầu ở 190°C khoảng 12 phút.\nBước 4: Dọn kèm bún tươi và dưa leo.',
    servingNote: 'Chấm nước mắm chua ngọt tỏi ớt.',
    items: [['NL37', '400', 'g'], ['NL33', '1', 'Bó'], ['NL29', '15', 'g'], ['NL63', '400', 'g']],
  }),
  dishRecipe({
    id: 'MA24', catId: 'DM06', name: 'Ức gà nướng mật ong rau củ', img: 'assets/img/catalog/recipe-ga-nuong-mat-ong.jpg',
    minutes: 35, difficulty: 'Dễ', servings: 2, calories: 380,
    prep: 'Ức gà khứa caro nhẹ ướp mật ong, tiêu và tỏi; khoai tây và cà rốt cắt múi.',
    steps: 'Bước 1: Xếp ức gà cùng khoai tây và cà rốt lên khay nướng.\nBước 2: Phết hỗn hợp mật ong, dầu hào lên mặt gà.\nBước 3: Nướng ở 185°C trong 22 phút đến khi gà chín vàng.\nBước 4: Thái lát mỏng và dùng nóng.',
    servingNote: 'Phù hợp thực đơn eat-clean giàu đạm.',
    items: [['NL09', '400', 'g'], ['NL64', '25', 'ml'], ['NL14', '200', 'g'], ['NL13', '150', 'g']],
  }),

  // DM07: Món Luộc & Hấp (4)
  dishRecipe({
    id: 'MA25', catId: 'DM07', name: 'Gà luộc lá chanh vàng óng', img: 'assets/img/catalog/recipe-ga-hap-hanh.jpg',
    minutes: 45, difficulty: 'Dễ', servings: 4, calories: 480,
    prep: 'Gà ta làm sạch xát muối gừng cho sạch da; chuẩn bị gừng đập dập, hành lá và chanh.',
    steps: 'Bước 1: Đặt gà vào nồi nước lạnh cùng gừng đập dập và hành lá, bật lửa vừa đến khi sôi nhẹ.\nBước 2: Hạ lửa thật nhỏ luộc liu riu 20 phút, sau đó tắt bếp đậy vung ngâm thêm 10 phút cho thịt chín mềm không bị rách da.\nBước 3: Vớt gà ra ngâm nước đá lạnh 5 phút để da giòn vàng óng.\nBước 4: Chặt miếng vừa ăn, rắc lá chanh thái sợi và dọn kèm muối tiêu chanh.',
    servingNote: 'Chấm muối tiêu chanh ớt hoặc nước mắm gừng.',
    items: [['NL42', '1', 'Con'], ['NL31', '30', 'g'], ['NL53', '1', 'Bó'], ['NL60', '100', 'g'], ['NL35', '10', 'g']],
  }),
  dishRecipe({
    id: 'MA26', catId: 'DM07', name: 'Nghêu hấp sả ớt thơm nồng', img: 'assets/img/catalog/recipe-ngheu-hap-sa.jpg',
    minutes: 15, difficulty: 'Dễ', servings: 3, calories: 210,
    prep: 'Nghêu ngâm nước ớt 1 giờ cho nhả cát; sả cây đập dập cắt khúc.',
    steps: 'Bước 1: Lót sả và ớt hiểm dưới đáy nồi.\nBước 2: Cho nghêu lên trên cùng ít nước lọc và gừng sợi.\nBước 3: Đậy nắp đun lửa lớn 5–7 phút đến khi nghêu mở miệng đều.\nBước 4: Múc ra tô dùng nóng ngay.',
    servingNote: 'Nước hấp nghêu ngọt thanh rất ngon.',
    items: [['NL23', '1', 'Kg'], ['NL33', '1', 'Bó'], ['NL30', '10', 'g'], ['NL60', '100', 'g']],
  }),
  dishRecipe({
    id: 'MA27', catId: 'DM07', name: 'Cá basa hấp xì dầu gừng hành', img: 'assets/img/catalog/recipe-ca-dieu-hong-hap-xi-dau.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 3, calories: 330,
    prep: 'Cá basa rửa sạch thấm khô; gừng và hành lá thái sợi mảnh.',
    steps: 'Bước 1: Đặt cá lên đĩa sâu lòng, rải gừng và hành lên mặt.\nBước 2: Hấp cách thủy 15 phút cho cá chín tới.\nBước 3: Pha xì dầu (dầu hào loãng) với ít nước hấp cá rưới lên.\nBước 4: Thêm hành ngò và dùng nóng.',
    servingNote: 'Ăn kèm cơm trắng hoặc cuốn bánh tráng.',
    items: [['NL56', '550', 'g'], ['NL31', '30', 'g'], ['NL53', '1', 'Bó'], ['NL34', '20', 'ml']],
  }),
  dishRecipe({
    id: 'MA28', catId: 'DM07', name: 'Mực ống hấp gừng hành lá', img: 'assets/img/catalog/recipe-muc-hap-gung.jpg',
    minutes: 15, difficulty: 'Dễ', servings: 2, calories: 240,
    prep: 'Mực ống làm sạch nguyên con, rạch nhẹ vài đường; gừng thái lát.',
    steps: 'Bước 1: Xếp gừng, hành lá và sả vào xửng hấp.\nBước 2: Đặt mực lên trên và hấp lửa lớn trong 7–8 phút.\nBước 3: Vớt mực cắt khoanh vừa ăn.\nBước 4: Pha nước mắm gừng ớt chấm kèm.',
    servingNote: 'Giữ trọn vị ngọt tự nhiên của mực tươi.',
    items: [['NL21', '450', 'g'], ['NL31', '30', 'g'], ['NL53', '1', 'Bó'], ['NL08', '25', 'ml']],
  }),

  // DM08: Gỏi & Salad (4)
  dishRecipe({
    id: 'MA29', catId: 'DM08', name: 'Gỏi xoài xanh tôm sú thịt', img: 'assets/img/catalog/recipe-goi-xoai-tom-kho.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 4, calories: 260,
    prep: 'Xoài bào sợi; tôm luộc bóc vỏ; cà rốt bào sợi ngâm giấm đường nhẹ.',
    steps: 'Bước 1: Pha nước trộn gỏi từ nước mắm, đường, nước cốt chanh và tỏi ớt.\nBước 2: Trộn xoài, cà rốt, tôm và thịt ba rọi luộc thái mỏng.\nBước 3: Rưới nước mắm gỏi trộn đều nhẹ tay.\nBước 4: Thêm rau thơm và dọn ra đĩa.',
    servingNote: 'Món khai vị chua ngọt kích thích vị giác.',
    items: [['NL07', '400', 'g'], ['NL05', '250', 'g'], ['NL13', '100', 'g'], ['NL08', '25', 'ml'], ['NL60', '80', 'g']],
  }),
  dishRecipe({
    id: 'MA30', catId: 'DM08', name: 'Gỏi gà bắp cải hành tây', img: 'assets/img/catalog/recipe-goi-ga-rau-ram.jpg',
    minutes: 30, difficulty: 'Dễ', servings: 3, calories: 290,
    prep: 'Ức gà luộc chín xé sợi; bắp cải và hành tây thái mỏng ngâm đá cho giòn.',
    steps: 'Bước 1: Vắt ráo nước bắp cải và hành tây.\nBước 2: Pha sốt trộn chanh, tỏi ớt và nước mắm Phú Quốc.\nBước 3: Trộn đều thịt gà xé cùng rau củ và hành ngò.\nBước 4: Bày ra đĩa, rắc thêm chút tiêu.',
    servingNote: 'Ăn kèm cháo gà hoặc bánh phồng tôm.',
    items: [['NL09', '350', 'g'], ['NL19', '300', 'g'], ['NL16', '100', 'g'], ['NL60', '80', 'g'], ['NL08', '25', 'ml']],
  }),
  dishRecipe({
    id: 'MA31', catId: 'DM08', name: 'Gỏi dưa leo tôm thẻ giòn mát', img: 'assets/img/catalog/recipe-goi-du-du-tai-heo.jpg',
    minutes: 20, difficulty: 'Dễ', servings: 3, calories: 220,
    prep: 'Dưa leo bỏ ruột thái lát xéo; tôm thẻ luộc chín bóc vỏ; cà rốt thái sợi.',
    steps: 'Bước 1: Xóc nhẹ dưa leo với chút muối 5 phút rồi vắt ráo để giữ độ giòn.\nBước 2: Pha nước mắm chanh tỏi ớt.\nBước 3: Trộn đều dưa leo, cà rốt, tôm thẻ và ngò rí.\nBước 4: Bày ra đĩa thưởng thức ngay.',
    servingNote: 'Thanh mát, ít dầu mỡ cho ngày hè.',
    items: [['NL18', '400', 'g'], ['NL54', '250', 'g'], ['NL13', '100', 'g'], ['NL60', '60', 'g']],
  }),
  dishRecipe({
    id: 'MA32', catId: 'DM08', name: 'Salad bơ sáp cà chua bi', img: 'assets/img/catalog/recipe-salad-bo-ca-chua.jpg',
    minutes: 15, difficulty: 'Dễ', servings: 2, calories: 280,
    prep: 'Bơ sáp gọt vỏ cắt khối vuông; cà chua bi bổ đôi; dưa leo cắt lát.',
    steps: 'Bước 1: Pha sốt chanh mật ong cùng tiêu đen.\nBước 2: Cho cà chua bi, dưa leo và bơ sáp vào tô lớn.\nBước 3: Rưới sốt nhẹ tay để bơ không bị nát.\nBước 4: Dọn ra đĩa dùng ngay.',
    servingNote: 'Bổ sung chất béo lành mạnh và vitamin.',
    items: [['NL25', '350', 'g'], ['NL04', '200', 'g'], ['NL18', '150', 'g'], ['NL60', '50', 'g'], ['NL64', '15', 'ml']],
  }),

  // DM09: Món Chay thanh đạm (4)
  dishRecipe({
    id: 'MA33', catId: 'DM09', name: 'Canh chua chay nấm đậu hũ', img: 'assets/img/catalog/recipe-canh-chua-chay.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 3, calories: 210,
    prep: 'Đậu hũ non cắt khối vuông; nấm rơm rửa sạch bổ đôi; cà chua, dứa và đậu bắp thái miếng.',
    steps: 'Bước 1: Xào thơm cà chua và dứa cho dậy màu đẹp.\nBước 2: Thêm nước lọc và nước cốt me đun sôi.\nBước 3: Cho nấm rơm, đậu bắp và đậu hũ non vào nấu 5 phút.\nBước 4: Nêm muối, đường vừa ăn và rắc hành ngò.',
    servingNote: 'Món canh chay thanh mát, dễ tiêu hóa.',
    items: [['NL32', '2', 'Hộp'], ['NL17', '1', 'Hộp'], ['NL04', '200', 'g'], ['NL59', '1', 'Quả'], ['NL50', '150', 'g'], ['NL65', '30', 'g']],
  }),
  dishRecipe({
    id: 'MA34', catId: 'DM09', name: 'Đậu hũ non kho nấm hương', img: 'assets/img/catalog/recipe-dau-hu-kho-nam.jpg',
    minutes: 25, difficulty: 'Dễ', servings: 3, calories: 260,
    prep: 'Đậu hũ cắt miếng vừa ăn; nấm hương và nấm rơm rửa sạch; cà rốt thái lát.',
    steps: 'Bước 1: Áp chảo nhẹ đậu hũ cho định hình.\nBước 2: Xào nấm hương cùng cà rốt và dầu hào chay.\nBước 3: Cho đậu hũ vào kho liu riu 10 phút với tiêu đen cho thấm.\nBước 4: Rắc hành lá thái nhỏ và dọn cơm.',
    servingNote: 'Ăn nóng với cơm gạo ST25.',
    items: [['NL32', '2', 'Hộp'], ['NL17', '1', 'Hộp'], ['NL13', '120', 'g'], ['NL35', '5', 'g']],
  }),
  dishRecipe({
    id: 'MA35', catId: 'DM09', name: 'Bún riêu chay đậu hũ cà chua', img: 'assets/img/catalog/recipe-bun-rieu-chay.jpg',
    minutes: 35, difficulty: 'Trung bình', servings: 4, calories: 340,
    prep: 'Cà chua bổ múi; nấm và đậu hũ thái miếng vừa ăn; bún tươi chuẩn bị sẵn.',
    steps: 'Bước 1: Ninh nước dùng rau củ từ cà rốt và bí đỏ lấy vị ngọt tự nhiên.\nBước 2: Xào cà chua, nấm rồi cho vào nồi nước dùng cùng đậu hũ non.\nBước 3: Nêm gia vị thanh nhẹ với chút me chua.\nBước 4: Trụng bún tươi và chan nước dùng nóng.',
    servingNote: 'Dùng kèm rau muống chẻ và chanh ớt.',
    items: [['NL63', '700', 'g'], ['NL32', '2', 'Hộp'], ['NL04', '250', 'g'], ['NL17', '1', 'Hộp'], ['NL13', '150', 'g']],
  }),
  dishRecipe({
    id: 'MA36', catId: 'DM09', name: 'Bông cải xanh xào nấm cà rốt', img: 'assets/img/catalog/recipe-bong-cai-xao-nam.jpg',
    minutes: 15, difficulty: 'Dễ', servings: 2, calories: 190,
    prep: 'Bông cải xanh tách nhánh chần sơ; nấm rơm cắt đôi; cà rốt tỉa lát mỏng.',
    steps: 'Bước 1: Phi thơm hành tỏi (hoặc hành boa-rô) trong chảo nóng.\nBước 2: Cho cà rốt và nấm vào đảo 2 phút.\nBước 3: Thêm bông cải xanh xào nhanh lửa lớn cùng gia vị chay.\nBước 4: Rắc tiêu đen và dọn ra đĩa.',
    servingNote: 'Rau củ giòn ngọt, nhiều chất xơ.',
    items: [['NL15', '350', 'g'], ['NL17', '1', 'Hộp'], ['NL13', '120', 'g']],
  }),

  // DM10: Cháo, Súp & Ăn sáng (4)
  dishRecipe({
    id: 'MA37', catId: 'DM10', name: 'Cháo thịt bằm cà rốt bổ dưỡng', img: 'assets/img/catalog/recipe-chao-thit-bam.jpg',
    minutes: 40, difficulty: 'Dễ', servings: 3, calories: 320,
    prep: 'Gạo vo sạch ngâm 20 phút; cà rốt băm hạt lựu; thịt heo xay ướp nhẹ nước mắm.',
    steps: 'Bước 1: Ninh gạo với tỷ lệ 1:8 đến khi hạt gạo nở nhuyễn.\nBước 2: Xào thơm thịt heo xay với cà rốt cho chín.\nBước 3: Cho thịt và cà rốt vào nồi cháo khuấy đều 5 phút.\nBước 4: Múc ra tô, thêm hành lá và tiêu xay.',
    servingNote: 'Phù hợp cho bữa sáng gia đình và trẻ nhỏ.',
    items: [['NL61', '200', 'g'], ['NL40', '220', 'g'], ['NL13', '120', 'g'], ['NL53', '1', 'Bó'], ['NL08', '15', 'ml']],
  }),
  dishRecipe({
    id: 'MA38', catId: 'DM10', name: 'Cháo nghêu gừng hành ấm bụng', img: 'assets/img/catalog/recipe-chao-ngheu.jpg',
    minutes: 40, difficulty: 'Dễ', servings: 3, calories: 290,
    prep: 'Nghêu rửa sạch luộc mở miệng lấy thịt và giữ lại phần nước luộc ngọt.',
    steps: 'Bước 1: Dùng nước luộc nghêu pha thêm nước lọc để ninh gạo nhuyễn.\nBước 2: Phi thơm hành tỏi, xào sơ thịt nghêu với chút nước mắm.\nBước 3: Trút thịt nghêu và gừng thái sợi vào nồi cháo đang sôi.\nBước 4: Rắc hành ngò và tiêu đen trước khi ăn.',
    servingNote: 'Ăn nóng giải cảm rất hiệu quả.',
    items: [['NL61', '200', 'g'], ['NL23', '800', 'g'], ['NL31', '25', 'g'], ['NL53', '1', 'Bó']],
  }),
  dishRecipe({
    id: 'MA39', catId: 'DM10', name: 'Cháo cá lóc đồng rau thơm', img: 'assets/img/catalog/recipe-chao-ca-loc.jpg',
    minutes: 45, difficulty: 'Trung bình', servings: 3, calories: 310,
    prep: 'Cá lóc làm sạch luộc chín với gừng, gỡ lấy phần thịt cá phi lê bỏ xương.',
    steps: 'Bước 1: Lọc nước luộc cá cho trong rồi dùng để ninh gạo thành cháo.\nBước 2: Xào nhẹ thịt cá lóc với hành và nước mắm cho thơm.\nBước 3: Cho thịt cá vào nồi cháo, nêm gia vị vừa ăn.\nBước 4: Múc ra tô, rắc gừng sợi, hành lá và tiêu.',
    servingNote: 'Chấm kèm nước mắm ớt gừng nếu thích đậm vị.',
    items: [['NL61', '200', 'g'], ['NL55', '500', 'g'], ['NL31', '25', 'g'], ['NL53', '1', 'Bó'], ['NL08', '20', 'ml']],
  }),
  dishRecipe({
    id: 'MA40', catId: 'DM10', name: 'Cháo sườn non ninh nhừ', img: 'assets/img/catalog/recipe-chao-suon.jpg',
    minutes: 60, difficulty: 'Dễ', servings: 4, calories: 390,
    prep: 'Sườn non chần nước sôi rửa sạch; gạo ST25 vo sạch.',
    steps: 'Bước 1: Hầm sườn non với nước lọc khoảng 30 phút cho ra nước ngọt.\nBước 2: Cho gạo vào nồi nước hầm sườn ninh thêm 25 phút đến khi cháo sánh mịn.\nBước 3: Nêm nước mắm Phú Quốc cho đậm đà.\nBước 4: Múc ra tô, rắc hành lá và tiêu đen.',
    servingNote: 'Dùng nóng vào buổi sáng hoặc tối nhẹ.',
    items: [['NL38', '500', 'g'], ['NL61', '250', 'g'], ['NL53', '1', 'Bó'], ['NL35', '5', 'g'], ['NL08', '20', 'ml']],
  }),
];

function validateUniqueCatalogImages(rootDir) {
  const checkUnique = (list, keyField, label) => {
    const seen = new Map();
    for (const item of list) {
      const img = item.hinh_anh;
      if (!img) {
        throw new Error(`${label} ${item[keyField]} thiếu hinh_anh`);
      }
      if (seen.has(img)) {
        throw new Error(
          `${label} ${item[keyField]} bị trùng ảnh "${img}" với ${seen.get(img)}`
        );
      }
      seen.set(img, item[keyField]);
      if (rootDir && img.startsWith('assets/')) {
        const abs = path.join(rootDir, img);
        if (!fs.existsSync(abs) || fs.statSync(abs).size === 0) {
          throw new Error(`Không tìm thấy file ảnh local: ${abs}`);
        }
      }
    }
  };

  checkUnique(categories, 'ma_nhom_nguyen_lieu', 'Category');
  checkUnique(dishCategories, 'ma_danh_muc_mon_an', 'DishCategory');
  checkUnique(ingredients, 'ma_nguyen_lieu', 'Ingredient');
  checkUnique(dishes, 'ma_mon_an', 'Dish');
}

module.exports = {
  stalls,
  categories,
  dishCategories,
  ingredients,
  dishes,
  validateUniqueCatalogImages,
};
