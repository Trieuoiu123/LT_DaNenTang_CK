const http = require('http');
const fs = require('fs');
const path = require('path');
const {
  stalls: catalogStalls,
  categories: catalogCategories,
  dishCategories: catalogDishCategories,
  ingredients: catalogIngredients,
  dishes: catalogDishes,
} = require('./scripts/catalog_data');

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

if (process.env.NODE_ENV === 'production') {
  console.error(
    '❌ mock_server.js chỉ dành cho môi trường phát triển (chấp nhận mọi mật khẩu). Không chạy ở production.'
  );
  process.exit(1);
}

const PORT = Number(process.env.PORT || 8000);
const HOST = process.env.HOST || '127.0.0.1';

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

const categories = catalogCategories.map((c) => ({ ...c }));

const ingredients = catalogIngredients.map((item) => ({
  ...item,
  gia_cuoi: String(item.gia_cuoi),
}));

const stalls = catalogStalls.map((s) => ({ ...s }));

const stallMap = Object.fromEntries(stalls.map((s) => [s.ma_gian_hang, s]));

// Tự động sinh danh sách nguyên liệu theo từng gian hàng từ 65 nguyên liệu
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

// Tự động sinh gian hàng bán cho từng nguyên liệu (đầy đủ 65 nguyên liệu)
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

// Mon an (dish) categories + 40 dishes synced from scripts/catalog_data.js
const monAnCategories = catalogDishCategories.map((c) => ({ ...c }));
const monAnList = catalogDishes.map((d) => ({ ...d }));

const sellersList = [
  { ma_nguoi_ban: 'SELLER_001', ma_nguoi_dung: 'SELLER_001', ten_nguoi_dung: 'Trần Thị Người Bán', ten_gian_hang: 'Sạp Thịt Cô Ba', ma_gian_hang: 'GH01', vi_tri: 'Khu A - Số 12', trang_thai: 'dang_hoat_dong', tinh_trang: false, ngay_dang_ky: '2022-01-15', so_dien_thoai: '0901234567', sdt: '0901234567', dia_chi: 'Kiot A12 - Chợ Bến Thành' },
  { ma_nguoi_ban: 'SELLER_002', ma_nguoi_dung: 'SELLER_002', ten_nguoi_dung: 'Nguyễn Văn Bảy', ten_gian_hang: 'Vựa Rau Sạch Chú Bảy', ma_gian_hang: 'GH02', vi_tri: 'Khu B - Số 05', trang_thai: 'dang_hoat_dong', tinh_trang: false, ngay_dang_ky: '2021-06-20', so_dien_thoai: '0902345678', sdt: '0902345678', dia_chi: 'Kiot B05 - Chợ Bến Thành' },
  { ma_nguoi_ban: 'SELLER_003', ma_nguoi_dung: 'SELLER_003', ten_nguoi_dung: 'Lê Minh Hải', ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương', ma_gian_hang: 'GH03', vi_tri: 'Khu C - Số 01', trang_thai: 'dang_hoat_dong', tinh_trang: false, ngay_dang_ky: '2023-03-01', so_dien_thoai: '0903456789', sdt: '0903456789', dia_chi: 'Kiot C01 - Chợ Bến Thành' },
];

const khuVucList = [
  {
    ma_khu_vuc: 'KV01',
    id: 'KV01',
    phuong: 'Quận 1, TP. Hồ Chí Minh',
    district_name: 'Quận 1, TP. Hồ Chí Minh',
    latitude: 10.7720,
    longitude: 106.6983,
    so_cho: 1,
    market_count: 1,
  },
  {
    ma_khu_vuc: 'KV02',
    id: 'KV02',
    phuong: 'Quận Hải Châu, Đà Nẵng',
    district_name: 'Quận Hải Châu, Đà Nẵng',
    latitude: 16.0680,
    longitude: 108.2244,
    so_cho: 1,
    market_count: 1,
  },
  {
    ma_khu_vuc: 'KV03',
    id: 'KV03',
    phuong: 'Quận Ngũ Hành Sơn, Đà Nẵng',
    district_name: 'Quận Ngũ Hành Sơn, Đà Nẵng',
    latitude: 16.0467,
    longitude: 108.2430,
    so_cho: 1,
    market_count: 1,
  },
];

const choList = [
  {
    ma_cho: 'C01',
    id: 'C01',
    ten_cho: 'Chợ Bến Thành',
    market_name: 'Chợ Bến Thành',
    ma_khu_vuc: 'KV01',
    district_id: 'KV01',
    ten_khu_vuc: 'Quận 1, TP. Hồ Chí Minh',
    district_name: 'Quận 1, TP. Hồ Chí Minh',
    dia_chi: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
    address: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
    hinh_anh: 'assets/img/shop_seller_1.png',
    so_gian_hang: stalls.filter((s) => s.ma_cho === 'C01').length,
  },
  {
    ma_cho: 'DN01',
    id: 'DN01',
    ten_cho: 'Chợ Hàn',
    market_name: 'Chợ Hàn',
    ma_khu_vuc: 'KV02',
    district_id: 'KV02',
    ten_khu_vuc: 'Quận Hải Châu, Đà Nẵng',
    district_name: 'Quận Hải Châu, Đà Nẵng',
    dia_chi: '119 Trần Phú, Hải Châu, Đà Nẵng',
    address: '119 Trần Phú, Hải Châu, Đà Nẵng',
    hinh_anh: 'assets/img/shop_seller_2.png',
    so_gian_hang: stalls.filter((s) => s.ma_cho === 'DN01').length,
  },
  {
    ma_cho: 'DN02',
    id: 'DN02',
    ten_cho: 'Chợ Bắc Mỹ An',
    market_name: 'Chợ Bắc Mỹ An',
    ma_khu_vuc: 'KV03',
    district_id: 'KV03',
    ten_khu_vuc: 'Quận Ngũ Hành Sơn, Đà Nẵng',
    district_name: 'Quận Ngũ Hành Sơn, Đà Nẵng',
    dia_chi: 'Ngũ Hành Sơn, Đà Nẵng',
    address: 'Ngũ Hành Sơn, Đà Nẵng',
    hinh_anh: 'assets/img/ingredient_category_trai_cay-2bc751.png',
    so_gian_hang: stalls.filter((s) => s.ma_cho === 'DN02').length,
  },
];

const storeReviews = {
  GH01: [
    {
      ma_danh_gia: 'DG001',
      ma_don_hang: 'DH001',
      ma_nguyen_lieu: 'NL01',
      rating: 5,
      binh_luan: 'Thịt tươi ngon, đóng gói sạch sẽ!',
      ngay_danh_gia: '2026-10-20T08:30:00.000Z',
      nguoi_danh_gia: { ma_nguoi_mua: 'BUYER_001', ten_hien_thi: 'Nguyễn Văn Người Mua' },
    },
    {
      ma_danh_gia: 'DG002',
      ma_don_hang: 'DH002',
      ma_nguyen_lieu: 'NL02',
      rating: 4,
      binh_luan: 'Giao hàng nhanh, đúng khối lượng.',
      ngay_danh_gia: '2026-10-18T10:15:00.000Z',
      nguoi_danh_gia: { ma_nguoi_mua: 'BUYER_002', ten_hien_thi: 'Trần Thị Khách Hàng' },
    },
  ],
};

let marketGridConfig = {
  grid_cell_width: 100,
  grid_cell_height: 100,
  grid_columns: 10,
  grid_rows: 10,
};

// ============================================================
// SERVER & AI HELPERS
// ============================================================

function stripDiacritics(str) {
  return (str || '')
    .toString()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'D')
    .toLowerCase()
    .trim();
}

function findMatchingDishes(rawQuery, limit = 3) {
  const normQuery = stripDiacritics(rawQuery);
  const stopWords = new Set([
    'nau', 'mon', 'mua', 'can', 'cho', 'voi', 'lam', 'hom', 'nay',
    'minh', 'toi', 'cong', 'thuc', 'cach', 'huong', 'dan', 'goi', 'y',
  ]);
  const tokens = normQuery
    .split(/[\s,.;!?]+/)
    .map((t) => t.trim())
    .filter((t) => t.length >= 2 && !stopWords.has(t));

  if (tokens.length === 0) return [];

  const scored = monAnList.map((dish) => {
    const normTitle = stripDiacritics(dish.ten_mon_an);
    let score = 0;
    if (normQuery.includes(normTitle) || normTitle.includes(normQuery)) {
      score += 100;
    }
    const phrase = tokens.join(' ');
    if (phrase.length >= 4 && normTitle.includes(phrase)) {
      score += 60;
    }
    for (const token of tokens) {
      if (normTitle.includes(token)) {
        score += 15;
      }
    }
    return { dish, score };
  });

  return scored
    .filter((x) => x.score >= 15)
    .sort((a, b) => b.score - a.score)
    .slice(0, limit)
    .map((x) => x.dish);
}

function fallbackDishPhoto(title) {
  const norm = stripDiacritics(title);
  const matched = findMatchingDishes(title, 1)[0];
  if (matched && matched.hinh_anh) return matched.hinh_anh;
  if (norm.includes('ga')) return 'assets/img/catalog/recipe-ga-hap-hanh.jpg';
  if (norm.includes('bo') || norm.includes('pho')) return 'assets/img/catalog/recipe-pho-bo-tai.jpg';
  if (norm.includes('tom') || norm.includes('canh chua')) return 'assets/img/catalog/recipe-canh-chua-tom.jpg';
  if (norm.includes('ca')) return 'assets/img/catalog/food-12.jpg';
  if (norm.includes('suon') || norm.includes('heo') || norm.includes('thit')) return 'assets/img/catalog/food-11.jpg';
  if (norm.includes('chao')) return 'assets/img/catalog/recipe-chao-thit-bam.jpg';
  if (norm.includes('goi') || norm.includes('salad')) return 'assets/img/catalog/recipe-goi-xoai-tom-kho.jpg';
  if (norm.includes('chay') || norm.includes('dau hu')) return 'assets/img/catalog/recipe-dau-hu-kho-nam.jpg';
  return 'assets/img/catalog/recipe-com-tam-suon.jpg';
}

function formatRecipeGuide(dish) {
  const ingLines = (dish.nguyen_lieu || [])
    .map((nl) => `- ${nl.ten_nguyen_lieu}: ${nl.dinh_luong} ${nl.don_vi_goc || nl.don_vi || ''}`.trim())
    .join('\n');
  const parts = [
    `🍽️ Công thức: ${dish.ten_mon_an} (${dish.khoang_thoi_gian || 30} phút • ${dish.khau_phan_tieu_chuan || 3} người ăn)`,
    '',
    '🛒 Nguyên liệu:',
    ingLines,
  ];
  if (dish.so_che) {
    parts.push('', '🔪 Sơ chế:', dish.so_che);
  }
  if (dish.cach_thuc_hien) {
    parts.push('', '👩‍🍳 Các bước thực hiện:', dish.cach_thuc_hien);
  }
  if (dish.cach_dung) {
    parts.push('', `💡 Mẹo nhỏ / Thưởng thức: ${dish.cach_dung}`);
  }
  return parts.join('\n');
}

function isRecipeRequest(rawMessage) {
  const norm = stripDiacritics(rawMessage);
  return (
    norm.includes('cong thuc') ||
    norm.includes('cach lam') ||
    norm.includes('cach nau') ||
    norm.includes('lam mon') ||
    norm.includes('nau mon')
  );
}

function ensureRecipeReply(rawMessage, parsed) {
  const msg = (parsed.message || '').toString().trim();
  const matchedDishes = findMatchingDishes(rawMessage, 1);
  if (matchedDishes.length === 0) return parsed;
  const primaryDish = matchedDishes[0];

  const hasSteps = /(buoc\s*1|1\.|\n-\s)/i.test(stripDiacritics(msg)) && msg.length >= 140;
  const nextMessage = (isRecipeRequest(rawMessage) && !hasSteps)
    ? formatRecipeGuide(primaryDish)
    : msg;

  const existingSuggestions = parsed.suggestions && typeof parsed.suggestions === 'object'
    ? parsed.suggestions
    : { mon_an: [], nguyen_lieu: [] };
  const monAn = Array.isArray(existingSuggestions.mon_an) && existingSuggestions.mon_an.length > 0
    ? existingSuggestions.mon_an
    : [{ ma_mon_an: primaryDish.ma_mon_an, ten_mon_an: primaryDish.ten_mon_an, hinh_anh: primaryDish.hinh_anh }];
  const nguyenLieu = Array.isArray(existingSuggestions.nguyen_lieu) && existingSuggestions.nguyen_lieu.length > 0
    ? existingSuggestions.nguyen_lieu
    : (primaryDish.nguyen_lieu || []).map((nl) => ({
        ma_nguyen_lieu: nl.ma_nguyen_lieu,
        ten_nguyen_lieu: nl.ten_nguyen_lieu,
        don_vi: nl.don_vi_ban || nl.don_vi,
        dinh_luong: `${nl.dinh_luong} ${nl.don_vi_goc || ''}`.trim(),
        hinh_anh: nl.hinh_anh,
      }));

  return {
    ...parsed,
    response_type: 'suggestions',
    message: nextMessage,
    suggestions: { mon_an: monAn, nguyen_lieu: nguyenLieu },
  };
}

function buildSmartLocalSuggestions(rawMessage) {
  const norm = stripDiacritics(rawMessage);
  const stopWords = new Set(['nau', 'mon', 'mua', 'can', 'cho', 'voi', 'lam', 'hom', 'nay', 'minh', 'cong', 'thuc', 'cach']);
  const tokens = norm
    .split(/[\s,.;!?]+/)
    .map((t) => t.trim())
    .filter((t) => t.length >= 2 && !stopWords.has(t));

  const matchedDishesFull = findMatchingDishes(rawMessage, 3);
  const matchedDishes = matchedDishesFull.map((m) => ({
    ma_mon_an: m.ma_mon_an,
    ten_mon_an: m.ten_mon_an,
    hinh_anh: m.hinh_anh,
  }));

  let matchedIngredients = [];
  if (matchedDishesFull.length > 0 && Array.isArray(matchedDishesFull[0].nguyen_lieu)) {
    for (const nl of matchedDishesFull[0].nguyen_lieu) {
      const ing = ingredients.find((i) => i.ma_nguyen_lieu === nl.ma_nguyen_lieu);
      if (ing) {
        matchedIngredients.push({
          ...ing,
          _dinhLuong: `${nl.dinh_luong} ${nl.don_vi_goc || ''}`.trim(),
        });
      }
    }
  }

  if (matchedIngredients.length === 0) {
    matchedIngredients = ingredients
      .filter((i) => {
        const name = stripDiacritics(i.ten_nguyen_lieu);
        return tokens.some((t) => name.includes(t));
      })
      .slice(0, 5);
  }

  if (matchedIngredients.length === 0 && (norm.includes('kho') || norm.includes('thit'))) {
    matchedIngredients.push(
      ingredients.find((i) => i.ma_nguyen_lieu === 'NL02'),
      ingredients.find((i) => i.ma_nguyen_lieu === 'NL08'),
      ingredients.find((i) => i.ma_nguyen_lieu === 'NL29')
    );
  } else if (matchedIngredients.length === 0 && (norm.includes('nau') || norm.includes('goi y') || norm.includes('canh'))) {
    matchedIngredients.push(...ingredients.slice(0, 4));
  }

  return {
    primaryDish: matchedDishesFull[0] || null,
    mon_an: matchedDishes,
    nguyen_lieu: matchedIngredients.filter(Boolean).map((i) => ({
      ma_nguyen_lieu: i.ma_nguyen_lieu,
      ten_nguyen_lieu: i.ten_nguyen_lieu,
      don_vi: i.don_vi,
      dinh_luong: i._dinhLuong || '1',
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
    const normTitle = stripDiacritics(title);
    const matchedDish =
      monAnList.find((m) => m.ma_mon_an === id) ||
      (normTitle ? findMatchingDishes(title, 1)[0] : null);
    const rawImg = (d && d.hinh_anh ? d.hinh_anh : '').toString().trim();
    const img = rawImg || (matchedDish ? matchedDish.hinh_anh : fallbackDishPhoto(title));
    return {
      ma_mon_an: matchedDish ? matchedDish.ma_mon_an : (id || 'MA01'),
      ten_mon_an: matchedDish ? matchedDish.ten_mon_an : (title || 'Món gợi ý'),
      hinh_anh: img,
    };
  });

  const nguyen_lieu = rawIngredients.map((item) => {
    const id = (item && item.ma_nguyen_lieu ? item.ma_nguyen_lieu : '').toString();
    const name = (item && item.ten_nguyen_lieu ? item.ten_nguyen_lieu : '').toString();
    const normName = stripDiacritics(name);
    const matched =
      ingredients.find((i) => i.ma_nguyen_lieu === id) ||
      ingredients.find((i) => normName && stripDiacritics(i.ten_nguyen_lieu).includes(normName)) ||
      ingredients.find((i) => normName && normName.includes(stripDiacritics(i.ten_nguyen_lieu)));

    const resolvedId = matched ? matched.ma_nguyen_lieu : id;
    const stall = matched ? (stallMap[matched.ma_gian_hang] || stalls[0]) : null;
    const rawImg = (item && item.hinh_anh ? item.hinh_anh : '').toString().trim();

    return {
      ma_nguyen_lieu: resolvedId,
      ten_nguyen_lieu: matched ? matched.ten_nguyen_lieu : name,
      don_vi: (item && item.don_vi ? item.don_vi : matched ? matched.don_vi : '').toString(),
      dinh_luong: item && item.dinh_luong !== undefined ? String(item.dinh_luong) : '1',
      hinh_anh: matched ? matched.hinh_anh : rawImg,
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
  return {
    page,
    limit,
    total: list.length,
    hasNext: page * limit < list.length,
  };
}

function paginateList(list, page = 1, limit = 12) {
  const safePage = Math.max(1, page);
  const safeLimit = Math.max(1, limit);
  const start = (safePage - 1) * safeLimit;
  return list.slice(start, start + safeLimit);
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

  if (req.method === 'GET' && pathname.startsWith('/assets/img/')) {
    const safeRel = path.normalize(pathname.replace(/^\/+/, ''));
    if (safeRel.startsWith(`assets${path.sep}img${path.sep}`)) {
      const absPath = path.join(__dirname, safeRel);
      if (fs.existsSync(absPath) && fs.statSync(absPath).isFile()) {
        const ext = path.extname(absPath).toLowerCase();
        const mime = ext === '.png' ? 'image/png'
          : ext === '.webp' ? 'image/webp'
          : ext === '.svg' ? 'image/svg+xml'
          : 'image/jpeg';
        res.writeHead(200, {
          'Content-Type': mime,
          'Access-Control-Allow-Origin': '*',
        });
        return fs.createReadStream(absPath).pipe(res);
      }
    }
  }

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
    if (pathname === '/api/buyer/khu-vuc' && req.method === 'GET') {
      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 12;
      return sendJson(res, 200, {
        data: paginateList(khuVucList, page, limit),
        meta: meta(khuVucList, page, limit),
      });
    }

    if (pathname === '/api/buyer/cho' && req.method === 'GET') {
      let list = [...choList];
      if (q.ma_khu_vuc) {
        list = list.filter((c) => c.ma_khu_vuc === q.ma_khu_vuc);
      }
      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 12;
      return sendJson(res, 200, {
        data: paginateList(list, page, limit),
        meta: meta(list, page, limit),
      });
    }

    if (pathname === '/api/buyer/danh-muc-nguyen-lieu') {
      return sendJson(res, 200, { data: categories, meta: meta(categories) });
    }

    if (pathname === '/api/buyer/danh-muc-mon-an') {
      return sendJson(res, 200, { data: monAnCategories, meta: meta(monAnCategories) });
    }

    // ─── BUYER: INGREDIENTS ─────────────────────────────────────
    if (pathname === '/api/buyer/nguyen-lieu' && req.method === 'GET') {
      let list = [...ingredients];
      if (q.ma_cho) {
        const choStallIds = new Set(stalls.filter((s) => s.ma_cho === q.ma_cho).map((s) => s.ma_gian_hang));
        list = list.filter((i) => choStallIds.has(i.ma_gian_hang));
      } else if (q.ma_khu_vuc) {
        const choIds = new Set(choList.filter((c) => c.ma_khu_vuc === q.ma_khu_vuc).map((c) => c.ma_cho));
        const choStallIds = new Set(stalls.filter((s) => choIds.has(s.ma_cho)).map((s) => s.ma_gian_hang));
        list = list.filter((i) => choStallIds.has(i.ma_gian_hang));
      }
      if (q.ma_nhom_nguyen_lieu) list = list.filter(i => i.ma_nhom_nguyen_lieu === q.ma_nhom_nguyen_lieu);
      if (q.search) {
        const normSearch = stripDiacritics(q.search);
        list = list.filter(i => stripDiacritics(i.ten_nguyen_lieu).includes(normSearch));
      }
      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 12;
      return sendJson(res, 200, { data: paginateList(list, page, limit), meta: meta(list, page, limit) });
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
      if (q.search) {
        const normSearch = stripDiacritics(q.search);
        list = list.filter(m => stripDiacritics(m.ten_mon_an).includes(normSearch));
      }
      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 12;
      return sendJson(res, 200, { data: paginateList(list, page, limit), meta: meta(list, page, limit) });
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
          so_che: dish.so_che || '',
          cach_thuc_hien: dish.cach_thuc_hien || '',
          cach_dung: dish.cach_dung || '',
          danh_muc: dish.danh_muc || [],
          nguyen_lieu: dish.nguyen_lieu || []
        }
      });
    }

    // ─── BUYER: STALLS & SHOPS ───────────────────────────────────
    if (pathname === '/api/buyer/gian-hang' && req.method === 'GET') {
      let list = [...stalls];
      if (q.ma_cho) {
        list = list.filter((s) => s.ma_cho === q.ma_cho);
      } else if (q.ma_khu_vuc) {
        const choIds = new Set(choList.filter((c) => c.ma_khu_vuc === q.ma_khu_vuc).map((c) => c.ma_cho));
        list = list.filter((s) => choIds.has(s.ma_cho));
      }
      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 30;
      return sendJson(res, 200, { data: paginateList(list, page, limit), meta: meta(list, page, limit) });
    }

    const shopProductsMatch = pathname.match(/^\/api\/buyer\/shops\/([^\/]+)\/products$/);
    if (shopProductsMatch && req.method === 'GET') {
      const id = shopProductsMatch[1];
      const stall = stalls.find((s) => s.ma_gian_hang === id) || stalls[0];
      const products = (stallIngredients[stall.ma_gian_hang] || []).map((p) => ({
        ma_nguyen_lieu: p.ma_nguyen_lieu,
        ten_nguyen_lieu: p.ten_nguyen_lieu,
        gia_cuoi: p.gia_cuoi,
        hinh_anh: p.hinh_anh,
        ma_gian_hang: stall.ma_gian_hang,
      }));
      return sendJson(res, 200, { success: true, products });
    }

    const shopDetailMatch = pathname.match(/^\/api\/buyer\/shops\/([^\/]+)$/);
    if (shopDetailMatch && req.method === 'GET') {
      const id = shopDetailMatch[1];
      const stall = stalls.find((s) => s.ma_gian_hang === id) || stalls[0];
      return sendJson(res, 200, {
        success: true,
        shop: {
          ma_gian_hang: stall.ma_gian_hang,
          ten_gian_hang: stall.ten_gian_hang,
          hinh_anh: stall.hinh_anh,
          danh_gia: stall.danh_gia,
          so_mat_hang_ban: stall.so_san_pham,
          so_don_hang_ban: stall.so_danh_gia,
          dia_chi: stall.dia_chi || stall.vi_tri,
        },
      });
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

    if (pathname === '/api/buyer/cart/dishes' && req.method === 'POST') {
      const dishId = j.dish_id;
      const dish = monAnList.find((d) => d.ma_mon_an === dishId) || monAnList[0];
      const dishIngredients = Array.isArray(dish?.nguyen_lieu) ? dish.nguyen_lieu : [];
      let addedCount = 0;
      for (const di of dishIngredients) {
        const matched = ingredients.find((i) => i.ma_nguyen_lieu === di.ma_nguyen_lieu);
        if (!matched) continue;
        const stall = stallMap[matched.ma_gian_hang] || stalls[0];
        const existing = cartItems.find(
          (c) => c.ingredient_id === matched.ma_nguyen_lieu && c.stall_id === stall.ma_gian_hang
        );
        if (existing) {
          existing.cart_quantity += 1;
          existing.line_total = existing.price * existing.cart_quantity;
        } else {
          cartItems.push({
            cart_item_id: `CI_${Date.now()}_${addedCount}`,
            ingredient_id: matched.ma_nguyen_lieu,
            ingredient_name: matched.ten_nguyen_lieu,
            stall_id: stall.ma_gian_hang,
            stall_name: stall.ten_gian_hang,
            ma_cho: stall.ma_cho || 'C01',
            cart_quantity: 1,
            price: Number(matched.gia_cuoi) || matched.gia_goc,
            line_total: Number(matched.gia_cuoi) || matched.gia_goc,
            hinh_anh: matched.hinh_anh,
          });
        }
        addedCount++;
      }
      if (addedCount === 0 && ingredients.length > 0) {
        const fallbackIng = ingredients[0];
        const stall = stallMap[fallbackIng.ma_gian_hang] || stalls[0];
        cartItems.push({
          cart_item_id: `CI_${Date.now()}`,
          ingredient_id: fallbackIng.ma_nguyen_lieu,
          ingredient_name: fallbackIng.ten_nguyen_lieu,
          stall_id: stall.ma_gian_hang,
          stall_name: stall.ten_gian_hang,
          ma_cho: stall.ma_cho || 'C01',
          cart_quantity: 1,
          price: Number(fallbackIng.gia_cuoi) || fallbackIng.gia_goc,
          line_total: Number(fallbackIng.gia_cuoi) || fallbackIng.gia_goc,
          hinh_anh: fallbackIng.hinh_anh,
        });
      }
      return sendJson(res, 200, {
        success: true,
        message: 'Đã thêm nguyên liệu món ăn vào giỏ hàng',
      });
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
        const page = parseInt(q.page) || 1;
        const limit = parseInt(q.limit) || 12;
        const paged = paginateList(orders, page, limit);
        return sendJson(res, 200, {
          success: true,
          items: paged,
          data: paged,
          total: orders.length,
          page,
          limit,
          totalPages: Math.max(1, Math.ceil(orders.length / limit)),
          meta: meta(orders, page, limit),
        });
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

    // ─── REVIEWS (STORE / BUYER) ────────────────────────────────
    const storeReviewsMatch = pathname.match(/^\/api\/review\/stores\/([^\/]+)\/reviews$/);
    if (storeReviewsMatch && req.method === 'GET') {
      const storeId = storeReviewsMatch[1];
      const items = storeReviews[storeId] || [];
      const total = items.length;
      const avg = total > 0
        ? Number((items.reduce((sum, r) => sum + (Number(r.rating) || 0), 0) / total).toFixed(1))
        : 5.0;
      return sendJson(res, 200, {
        success: true,
        total,
        avg,
        items,
      });
    }

    if (pathname === '/api/review/reviews' && req.method === 'POST') {
      const storeId = (j.ma_gian_hang || 'GH01').toString();
      const rating = Number(j.rating) || 5;
      const newReview = {
        ma_danh_gia: `DG_${Date.now()}`,
        ma_don_hang: (j.ma_don_hang || '').toString(),
        ma_nguyen_lieu: (j.ma_nguyen_lieu || '').toString(),
        rating,
        binh_luan: (j.binh_luan || '').toString(),
        ngay_danh_gia: new Date().toISOString(),
        nguoi_danh_gia: {
          ma_nguoi_mua: 'BUYER_001',
          ten_hien_thi: 'Nguyễn Văn Người Mua',
        },
      };
      if (!storeReviews[storeId]) storeReviews[storeId] = [];
      storeReviews[storeId].unshift(newReview);
      const items = storeReviews[storeId];
      const avg = Number((items.reduce((sum, r) => sum + (Number(r.rating) || 0), 0) / items.length).toFixed(1));
      return sendJson(res, 200, {
        success: true,
        review: newReview,
        danh_gia_tb: avg,
        message: 'Đánh giá thành công',
      });
    }

    // ─── MARKET MANAGER ENDPOINTS ────────────────────────────────
    if (pathname === '/api/market-manager/market') {
      return sendJson(res, 200, {
        success: true,
        data: {
          market_id: 'C01', ma_cho: 'C01',
          market_name: 'Chợ Bến Thành', ten_cho: 'Chợ Bến Thành',
          ma_khu_vuc: 'KV01', khu_vuc: 'Quận 1, TP. Hồ Chí Minh',
          address: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
          dia_chi: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
          hinh_anh: 'assets/img/shop_seller_1.png',
          grid_cell_width: marketGridConfig.grid_cell_width,
          grid_cell_height: marketGridConfig.grid_cell_height,
          grid_columns: marketGridConfig.grid_columns,
          grid_rows: marketGridConfig.grid_rows,
          total_stalls: 120, so_gian_hang: 120,
          active_stalls: 98, so_gian_hang_hoat_dong: 98,
          manager_name: 'Ban Quản Lý Chợ Bến Thành',
          phone: '028 3822 0012', so_dien_thoai: '028 3822 0012',
          open_time: '06:00', close_time: '19:00'
        }
      });
    }

    if (pathname === '/api/market-manager/map' && req.method === 'GET') {
      return sendJson(res, 200, {
        success: true,
        data: {
          market: {
            ma_cho: 'C01',
            ten_cho: 'Chợ Bến Thành',
            dia_chi: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
            hinh_anh: 'assets/img/shop_seller_1.png',
            grid_rows: marketGridConfig.grid_rows,
            grid_columns: marketGridConfig.grid_columns,
          },
          grid: {
            cell_width: marketGridConfig.grid_cell_width,
            cell_height: marketGridConfig.grid_cell_height,
            rows: marketGridConfig.grid_rows,
            columns: marketGridConfig.grid_columns,
          },
          stores: stalls.map((s) => ({
            ma_gian_hang: s.ma_gian_hang,
            ten_gian_hang: s.ten_gian_hang,
            vi_tri: s.vi_tri,
            grid_row: s.grid_row,
            grid_col: s.grid_col,
            grid_floor: s.grid_floor,
            hinh_anh: s.hinh_anh,
            danh_gia_tb: s.danh_gia,
            nguoi_dung: {
              ma_nguoi_dung: s.ownerId || 'SELLER_001',
              ten_nguoi_dung: s.ownerName || 'Tiểu thương',
              sdt: s.so_dien_thoai || '0901234567',
            },
          })),
        },
      });
    }

    if (pathname === '/api/market-manager/grid-config' && req.method === 'PUT') {
      marketGridConfig = {
        grid_cell_width: Number(j.grid_cell_width) || marketGridConfig.grid_cell_width,
        grid_cell_height: Number(j.grid_cell_height) || marketGridConfig.grid_cell_height,
        grid_columns: Number(j.grid_columns) || marketGridConfig.grid_columns,
        grid_rows: Number(j.grid_rows) || marketGridConfig.grid_rows,
      };
      return sendJson(res, 200, { success: true, message: 'Cập nhật lưới thành công' });
    }

    const managerMapMatch = pathname.match(/^\/api\/market-manager\/map\/([^\/]+)$/);
    if (managerMapMatch && req.method === 'PUT') {
      const id = managerMapMatch[1];
      const targetStall = stalls.find((s) => s.ma_gian_hang === id);
      if (targetStall) {
        if (j.grid_row !== undefined) targetStall.grid_row = Number(j.grid_row);
        if (j.grid_col !== undefined) targetStall.grid_col = Number(j.grid_col);
        if (j.grid_floor !== undefined) targetStall.grid_floor = Number(j.grid_floor);
      }
      return sendJson(res, 200, { success: true, message: 'Cập nhật vị trí gian hàng thành công' });
    }

    if (pathname === '/api/market-manager/sellers') {
      if (req.method === 'POST') {
        const newSellerId = `SELLER_${Date.now()}`;
        const newStallId = `GH_${Date.now()}`;
        sellersList.push({
          ma_nguoi_ban: newSellerId,
          ma_nguoi_dung: newSellerId,
          ten_nguoi_dung: (j.ten_nguoi_dung || 'Tiểu thương mới').toString(),
          ten_gian_hang: (j.ten_gian_hang || 'Gian hàng mới').toString(),
          ma_gian_hang: newStallId,
          vi_tri: (j.vi_tri || 'Khu A').toString(),
          trang_thai: 'dang_hoat_dong',
          tinh_trang: false,
          ngay_dang_ky: new Date().toISOString().split('T')[0],
          so_dien_thoai: (j.sdt || '0900000000').toString(),
          sdt: (j.sdt || '0900000000').toString(),
          dia_chi: (j.dia_chi || 'Chợ Bến Thành').toString(),
        });
        return sendJson(res, 200, { success: true, message: 'Thêm tiểu thương thành công' });
      }

      const page = parseInt(q.page) || 1;
      const limit = parseInt(q.limit) || 10;
      const formattedSellers = paginateList(sellersList, page, limit).map((s) => {
        const matchedStall = stalls.find((st) => st.ma_gian_hang === s.ma_gian_hang);
        return {
          ma_nguoi_dung: s.ma_nguoi_dung || s.ma_nguoi_ban,
          ten_nguoi_dung: s.ten_nguoi_dung,
          sdt: s.sdt || s.so_dien_thoai,
          dia_chi: s.dia_chi || 'Chợ Bến Thành',
          tinh_trang: Boolean(s.tinh_trang),
          gian_hang: [
            {
              ma_gian_hang: s.ma_gian_hang,
              ten_gian_hang: s.ten_gian_hang,
              vi_tri: s.vi_tri || matchedStall?.vi_tri || 'Khu A',
              ngay_dang_ky: s.ngay_dang_ky,
              grid_row: matchedStall?.grid_row ?? null,
              grid_col: matchedStall?.grid_col ?? null,
              grid_floor: matchedStall?.grid_floor ?? 1,
            },
          ],
        };
      });
      return sendJson(res, 200, {
        success: true,
        data: formattedSellers,
        pagination: {
          page,
          limit,
          total: sellersList.length,
          totalPages: Math.max(1, Math.ceil(sellersList.length / limit)),
        },
      });
    }

    if (pathname === '/api/market-manager/users') {
      return sendJson(res, 200, { data: sellersList, meta: meta(sellersList) });
    }

    if (pathname.startsWith('/api/market-manager/stalls') && req.method === 'PUT') {
      return sendJson(res, 200, { success: true, message: 'Cập nhật gian hàng thành công' });
    }

    // ─── SEARCH ──────────────────────────────────────────────────
    if (pathname === '/api/search' && req.method === 'GET') {
      const keyword = stripDiacritics(q.q || q.keyword || q.search || '');
      const matchedStalls = stalls
        .filter((s) => !keyword || stripDiacritics(s.ten_gian_hang).includes(keyword))
        .map((s) => ({
          id: s.ma_gian_hang,
          ma_gian_hang: s.ma_gian_hang,
          name: s.ten_gian_hang,
          ten_gian_hang: s.ten_gian_hang,
          type: 'stall',
          image: s.hinh_anh,
          hinh_anh: s.hinh_anh,
        }));
      const matchedDishes = monAnList
        .filter((d) => !keyword || stripDiacritics(d.ten_mon_an).includes(keyword))
        .map((d) => ({
          id: d.ma_mon_an,
          ma_mon_an: d.ma_mon_an,
          name: d.ten_mon_an,
          ten_mon_an: d.ten_mon_an,
          type: 'dish',
          image: d.hinh_anh,
          hinh_anh: d.hinh_anh,
        }));
      const matchedIngredients = ingredients
        .filter((i) => !keyword || stripDiacritics(i.ten_nguyen_lieu).includes(keyword))
        .map((i) => ({
          id: i.ma_nguyen_lieu,
          ma_nguyen_lieu: i.ma_nguyen_lieu,
          name: i.ten_nguyen_lieu,
          ten_nguyen_lieu: i.ten_nguyen_lieu,
          type: 'ingredient',
          image: i.hinh_anh,
          hinh_anh: i.hinh_anh,
        }));
      return sendJson(res, 200, {
        success: true,
        data: {
          stalls: matchedStalls,
          dishes: matchedDishes,
          ingredients: matchedIngredients,
        },
      });
    }

    if (pathname === '/api/buyer/search') {
      const keyword = stripDiacritics(q.q || q.keyword || q.search || '');
      const ingResults = ingredients.filter((i) => stripDiacritics(i.ten_nguyen_lieu).includes(keyword));
      const stallResults = stalls.filter((s) => stripDiacritics(s.ten_gian_hang).includes(keyword));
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
          const dishContext = monAnList.map((d) => ({
            ma_mon_an: d.ma_mon_an,
            ten_mon_an: d.ten_mon_an,
            hinh_anh: d.hinh_anh,
            danh_muc: (d.danh_muc || []).map((c) => c.ten_danh_muc_mon_an).join(', '),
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
                  text: `Bạn là trợ lý đi chợ & đầu bếp thông minh DNGO.
Hãy trả lời bằng tiếng Việt hữu ích và LUÔN trả về JSON hợp lệ theo schema:
{
  "response_type": "text" | "suggestions",
  "message": "câu trả lời cho người dùng",
  "suggestions": {
    "mon_an": [{"ma_mon_an": "", "ten_mon_an": "", "hinh_anh": ""}],
    "nguyen_lieu": [{"ma_nguyen_lieu": "", "ten_nguyen_lieu": "", "don_vi": "", "dinh_luong": ""}]
  }
}
QUY TẮC BẮT BUỘC KHI NGƯỜI DÙNG HỎI CÔNG THỨC / CÁCH NẤU / CÁCH LÀM MÓN ĂN:
1. Trường "message" PHẢI trình bày đầy đủ công thức rõ ràng (xuống dòng bằng \\n):
   - Thời gian nấu & khẩu phần.
   - Nguyên liệu & định lượng cụ thể.
   - Sơ chế.
   - Các bước nấu chi tiết đánh số (Bước 1, Bước 2, Bước 3, Bước 4...).
   - Mẹo nhỏ / Cách dùng.
   TUYỆT ĐỐI KHÔNG chỉ viết 1 câu giới thiệu cụt lủn mà thiếu các bước chế biến!
2. Ưu tiên chọn đúng ma_mon_an và hinh_anh từ danh sách món ăn bên dưới nếu có món phù hợp.
3. Chọn các nguyên liệu phù hợp nhất từ danh sách nguyên liệu trong chợ để người dùng thêm ngay vào giỏ hàng.

Danh sách món ăn trong DNGO: ${JSON.stringify(dishContext)}
Danh sách nguyên liệu trong chợ: ${JSON.stringify(catalogContext)}`,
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

            const guarded = ensureRecipeReply(rawMessage, parsed);
            return sendJson(res, 200, {
              success: true,
              response_type: guarded.response_type || 'text',
              message: guarded.message || '',
              conversation_id: conversationId,
              suggestions: enrichAiSuggestions(guarded.suggestions),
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
      const fallbackMessage = smartFallback.primaryDish
        ? formatRecipeGuide(smartFallback.primaryDish)
        : (hasAny
            ? `DNGO gợi ý các nguyên liệu phù hợp nhất cho "${rawMessage}":`
            : `Mình đã ghi nhận yêu cầu "${rawMessage}". Bạn muốn tìm công thức món ăn hay nguyên liệu cụ thể nào?`);
      return sendJson(res, 200, {
        success: true,
        response_type: hasAny ? 'suggestions' : 'text',
        message: fallbackMessage,
        conversation_id: conversationId,
        suggestions: enrichAiSuggestions(smartFallback),
      });
    }

    // ─── CATCH-ALL ───────────────────────────────────────────────
    console.log(`  ⚠️  [UNMATCHED] ${req.method} ${pathname}`);
    return sendJson(res, 200, { success: true, data: [], message: 'OK (mock fallback)' });
  });
});

server.listen(PORT, HOST, () => {
  console.log('\n🚀 ═══════════════════════════════════════════');
  console.log(`   DNGO Local Mock Backend chạy tại http://${HOST}:${PORT}`);
  console.log(`   http://localhost:${PORT}/api`);
  console.log('   ⚠️  CHỈ DÙNG CHO PHÁT TRIỂN (không chạy ở production)');
  console.log('═══════════════════════════════════════════\n');
  console.log('📋 Tài khoản demo:');
  console.log('   nguoimua / (bất kỳ mật khẩu) → Người mua');
  console.log('   nguoiban / (bất kỳ mật khẩu) → Người bán');
  console.log('   admin    / (bất kỳ mật khẩu) → Quản lý chợ\n');
});
