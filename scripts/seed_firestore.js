/**
 * Script nạp dữ liệu mẫu (markets, stalls, categories, ingredients, dishes, reviews)
 * và 3 tài khoản demo (nguoi_mua, nguoi_ban, quan_ly_cho) lên Firebase Auth + Firestore.
 *
 * Cách dùng:
 *   1. Kiểm tra schema không cần kết nối mạng: node scripts/seed_firestore.js --dry-run
 *   2. Seed lên Firestore Emulator:           FIRESTORE_EMULATOR_HOST=localhost:8080 node scripts/seed_firestore.js
 *   3. Seed lên Firebase Project thật:        Đặt file serviceAccountKey.json ở thư mục gốc rồi chạy:
 *                                             node scripts/seed_firestore.js
 */
const fs = require('fs');
const path = require('path');
const admin = require('../functions/node_modules/firebase-admin');

const isDryRun = process.argv.includes('--dry-run');
const projectId = 'dngo-market-app';

const demoUsers = [
  {
    uid: 'BUYER_001',
    username: 'nguoimua',
    email: 'nguoimua@dngo.local',
    password: process.env.DNGO_DEMO_PASSWORD || 'Dngo@123456',
    fullName: 'Nguyễn Văn Người Mua',
    role: 'nguoi_mua',
    phone: '0912345678',
    address: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM',
    gender: 'M',
  },
  {
    uid: 'SELLER_001',
    username: 'nguoiban',
    email: 'nguoiban@dngo.local',
    password: process.env.DNGO_DEMO_PASSWORD || 'Dngo@123456',
    fullName: 'Trần Thị Người Bán',
    role: 'nguoi_ban',
    phone: '0901234567',
    address: 'Kiot A12 - Chợ Bến Thành, Quận 1, TP.HCM',
    gender: 'F',
    stallId: 'GH01',
  },
  {
    uid: 'ADMIN_001',
    username: 'admin',
    email: 'admin@dngo.local',
    password: process.env.DNGO_DEMO_PASSWORD || 'Dngo@123456',
    fullName: 'Ban Quản Lý Chợ Bến Thành',
    role: 'quan_ly_cho',
    phone: '0988888888',
    address: 'Văn phòng BQL Chợ Bến Thành, Quận 1, TP.HCM',
    gender: 'M',
  },
];

const markets = [
  {
    id: 'C01',
    ma_cho: 'C01',
    ten_cho: 'Chợ Bến Thành',
    dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM',
    mo_ta: 'Chợ truyền thống trung tâm Quận 1 với đầy đủ mặt hàng tươi sống.',
    so_gian_hang: 3,
  },
];

const stalls = [
  {
    id: 'GH01',
    ma_gian_hang: 'GH01',
    ten_gian_hang: 'Sạp Thịt Cô Ba',
    vi_tri: 'Khu A - Số 12',
    so_dien_thoai: '0901234567',
    dia_chi: 'Kiot A12 - Chợ Bến Thành',
    danh_gia: 4.9,
    rating: 4.9,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 14,
    so_danh_gia: 128,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'https://images.unsplash.com/photo-1544025162-d76694265947?w=400',
  },
  {
    id: 'GH02',
    ma_gian_hang: 'GH02',
    ten_gian_hang: 'Vựa Rau Sạch Chú Bảy',
    vi_tri: 'Khu B - Số 05',
    so_dien_thoai: '0902345678',
    dia_chi: 'Kiot B05 - Chợ Bến Thành',
    danh_gia: 4.8,
    rating: 4.8,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 15,
    so_danh_gia: 203,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'https://images.unsplash.com/photo-1488459716781-31db52582fe9?w=400',
  },
  {
    id: 'GH03',
    ma_gian_hang: 'GH03',
    ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương',
    vi_tri: 'Khu C - Số 01',
    so_dien_thoai: '0903456789',
    dia_chi: 'Kiot C01 - Chợ Bến Thành',
    danh_gia: 5.0,
    rating: 5.0,
    tinh_trang: 'dang_mo_cua',
    so_san_pham: 6,
    so_danh_gia: 89,
    ma_cho: 'C01',
    ownerId: 'SELLER_001',
    hinh_anh: 'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?w=400',
  },
];

const categories = [
  {
    id: 'CAT01',
    ma_nhom_nguyen_lieu: 'CAT01',
    ten_nhom_nguyen_lieu: 'Thịt & Trứng tươi',
    hinh_anh: 'https://www.themealdb.com/images/ingredients/Beef.png',
    so_nguyen_lieu: 6,
  },
  {
    id: 'CAT02',
    ma_nhom_nguyen_lieu: 'CAT02',
    ten_nhom_nguyen_lieu: 'Rau củ quả',
    hinh_anh: 'https://www.themealdb.com/images/ingredients/Spinach.png',
    so_nguyen_lieu: 10,
  },
  {
    id: 'CAT03',
    ma_nhom_nguyen_lieu: 'CAT03',
    ten_nhom_nguyen_lieu: 'Hải sản tươi sống',
    hinh_anh: 'https://www.themealdb.com/images/ingredients/Prawns.png',
    so_nguyen_lieu: 6,
  },
  {
    id: 'CAT04',
    ma_nhom_nguyen_lieu: 'CAT04',
    ten_nhom_nguyen_lieu: 'Trái cây tươi',
    hinh_anh: 'https://www.themealdb.com/images/ingredients/Mango.png',
    so_nguyen_lieu: 5,
  },
  {
    id: 'CAT05',
    ma_nhom_nguyen_lieu: 'CAT05',
    ten_nhom_nguyen_lieu: 'Gia vị & Đồ khô',
    hinh_anh: 'https://www.themealdb.com/images/ingredients/Fish%20Sauce.png',
    so_nguyen_lieu: 8,
  },
];

const stallLookup = Object.fromEntries(stalls.map((s) => [s.ma_gian_hang, s]));

const ingredientSpecs = [
  // CAT01 - Thịt & Trứng tươi (GH01)
  { id: 'NL01', ten: 'Thịt ba chỉ bò Úc', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 220000, giaCuoi: 220000, stock: 50, img: 'https://www.themealdb.com/images/ingredients/Beef.png' },
  { id: 'NL02', ten: 'Thịt heo ba rọi rút sườn', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 140000, giaCuoi: 133000, stock: 30, img: 'https://www.themealdb.com/images/ingredients/Pork.png' },
  { id: 'NL09', ten: 'Ức gà phi lê tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 85000, giaCuoi: 85000, stock: 40, img: 'https://www.themealdb.com/images/ingredients/Chicken%20Breast.png' },
  { id: 'NL10', ten: 'Đùi gà góc tư tươi', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 75000, giaCuoi: 75000, stock: 35, img: 'https://www.themealdb.com/images/ingredients/Chicken%20Legs.png' },
  { id: 'NL11', ten: 'Trứng gà ta sạch vỉ 10 quả', donVi: 'Vỉ', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 38000, giaCuoi: 38000, stock: 80, img: 'https://www.themealdb.com/images/ingredients/Eggs.png' },
  { id: 'NL12', ten: 'Thịt vịt xiêm làm sẵn', donVi: 'Kg', stallId: 'GH01', catId: 'CAT01', catName: 'Thịt & Trứng tươi', giaGoc: 115000, giaCuoi: 115000, stock: 20, img: 'https://www.themealdb.com/images/ingredients/Duck.png' },

  // CAT02 - Rau củ quả (GH02)
  { id: 'NL03', ten: 'Rau xanh sạch theo mùa', donVi: 'Bó', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 18000, giaCuoi: 18000, stock: 100, img: 'https://www.themealdb.com/images/ingredients/Spinach.png' },
  { id: 'NL04', ten: 'Cà chua bi Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 35000, giaCuoi: 35000, stock: 60, img: 'https://www.themealdb.com/images/ingredients/Tomatoes.png' },
  { id: 'NL13', ten: 'Cà rốt Đà Lạt tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 28000, giaCuoi: 28000, stock: 70, img: 'https://www.themealdb.com/images/ingredients/Carrots.png' },
  { id: 'NL14', ten: 'Khoai tây vàng Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 32000, giaCuoi: 32000, stock: 65, img: 'https://www.themealdb.com/images/ingredients/Potatoes.png' },
  { id: 'NL15', ten: 'Bông cải xanh Súp lơ', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 45000, giaCuoi: 45000, stock: 45, img: 'https://www.themealdb.com/images/ingredients/Broccoli.png' },
  { id: 'NL16', ten: 'Hành tây củ tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 26000, giaCuoi: 26000, stock: 80, img: 'https://www.themealdb.com/images/ingredients/Onion.png' },
  { id: 'NL17', ten: 'Nấm rơm & nấm hương tươi', donVi: 'Hộp', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 65000, giaCuoi: 65000, stock: 40, img: 'https://www.themealdb.com/images/ingredients/Mushrooms.png' },
  { id: 'NL18', ten: 'Dưa leo baby sạch', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 24000, giaCuoi: 24000, stock: 75, img: 'https://www.themealdb.com/images/ingredients/Cucumber.png' },
  { id: 'NL19', ten: 'Bắp cải trắng Đà Lạt', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 22000, giaCuoi: 22000, stock: 90, img: 'https://www.themealdb.com/images/ingredients/Cabbage.png' },
  { id: 'NL20', ten: 'Bí đỏ hồ lô tươi', donVi: 'Kg', stallId: 'GH02', catId: 'CAT02', catName: 'Rau củ quả', giaGoc: 25000, giaCuoi: 25000, stock: 55, img: 'https://www.themealdb.com/images/ingredients/Pumpkin.png' },

  // CAT03 - Hải sản tươi sống (GH03)
  { id: 'NL05', ten: 'Tôm sú sống tự nhiên', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 250000, giaCuoi: 237500, stock: 25, img: 'https://www.themealdb.com/images/ingredients/Prawns.png' },
  { id: 'NL06', ten: 'Cá hồi Na Uy phi lê', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 380000, giaCuoi: 380000, stock: 15, img: 'https://www.themealdb.com/images/ingredients/Salmon.png' },
  { id: 'NL21', ten: 'Mực ống tươi Phan Thiết', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 240000, giaCuoi: 240000, stock: 22, img: 'https://www.themealdb.com/images/ingredients/Squid.png' },
  { id: 'NL22', ten: 'Cá thu tươi cắt khúc', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 210000, giaCuoi: 210000, stock: 30, img: 'https://www.themealdb.com/images/ingredients/Mackerel.png' },
  { id: 'NL23', ten: 'Nghêu lụa sống sạch cát', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 65000, giaCuoi: 65000, stock: 45, img: 'https://www.themealdb.com/images/ingredients/Clams.png' },
  { id: 'NL24', ten: 'Cá ngừ đại dương phi lê', donVi: 'Kg', stallId: 'GH03', catId: 'CAT03', catName: 'Hải sản tươi sống', giaGoc: 195000, giaCuoi: 195000, stock: 20, img: 'https://www.themealdb.com/images/ingredients/Tuna.png' },

  // CAT04 - Trái cây tươi (GH02)
  { id: 'NL07', ten: 'Xoài cát Hòa Lộc', donVi: 'Kg', stallId: 'GH02', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 80000, giaCuoi: 80000, stock: 40, img: 'https://www.themealdb.com/images/ingredients/Mango.png' },
  { id: 'NL25', ten: 'Bơ sáp Đắk Lắk', donVi: 'Kg', stallId: 'GH02', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 65000, giaCuoi: 65000, stock: 35, img: 'https://www.themealdb.com/images/ingredients/Avocado.png' },
  { id: 'NL26', ten: 'Cam sành Vĩnh Long', donVi: 'Kg', stallId: 'GH02', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 35000, giaCuoi: 35000, stock: 60, img: 'https://www.themealdb.com/images/ingredients/Orange.png' },
  { id: 'NL27', ten: 'Chuối sứ chín cây', donVi: 'Nải', stallId: 'GH02', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 22000, giaCuoi: 22000, stock: 50, img: 'https://www.themealdb.com/images/ingredients/Banana.png' },
  { id: 'NL28', ten: 'Táo giòn nhập khẩu', donVi: 'Kg', stallId: 'GH02', catId: 'CAT04', catName: 'Trái cây tươi', giaGoc: 78000, giaCuoi: 78000, stock: 40, img: 'https://www.themealdb.com/images/ingredients/Apple.png' },

  // CAT05 - Gia vị & Đồ khô (GH01)
  { id: 'NL08', ten: 'Nước mắm Phú Quốc 35 độ', donVi: 'Chai', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 45000, giaCuoi: 45000, stock: 60, img: 'https://www.themealdb.com/images/ingredients/Fish%20Sauce.png' },
  { id: 'NL29', ten: 'Tỏi Lý Sơn nguyên củ', donVi: 'Gói', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 55000, giaCuoi: 55000, stock: 70, img: 'https://www.themealdb.com/images/ingredients/Garlic.png' },
  { id: 'NL30', ten: 'Ớt hiểm đỏ tươi', donVi: 'Gói', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 15000, giaCuoi: 15000, stock: 90, img: 'https://www.themealdb.com/images/ingredients/Red%20Chilli.png' },
  { id: 'NL31', ten: 'Gừng tươi nguyên củ', donVi: 'Gói', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 20000, giaCuoi: 20000, stock: 80, img: 'https://www.themealdb.com/images/ingredients/Ginger.png' },
  { id: 'NL32', ten: 'Đậu hũ non tươi sạch', donVi: 'Hộp', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 12000, giaCuoi: 12000, stock: 100, img: 'https://www.themealdb.com/images/ingredients/Tofu.png' },
  { id: 'NL33', ten: 'Sả cây tươi sạch', donVi: 'Bó', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 14000, giaCuoi: 14000, stock: 85, img: 'https://www.themealdb.com/images/ingredients/Lemongrass.png' },
  { id: 'NL34', ten: 'Dầu hào đậm đặc', donVi: 'Chai', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 32000, giaCuoi: 32000, stock: 55, img: 'https://www.themealdb.com/images/ingredients/Oyster%20Sauce.png' },
  { id: 'NL35', ten: 'Tiêu đen Phú Quốc nguyên hạt', donVi: 'Lọ', stallId: 'GH01', catId: 'CAT05', catName: 'Gia vị & Đồ khô', giaGoc: 48000, giaCuoi: 48000, stock: 50, img: 'https://www.themealdb.com/images/ingredients/Black%20Pepper.png' },
];

const ingredients = ingredientSpecs.map((item) => {
  const st = stallLookup[item.stallId] || stalls[0];
  return {
    id: item.id,
    ma_nguyen_lieu: item.id,
    ten_nguyen_lieu: item.ten,
    don_vi: item.donVi,
    categoryId: item.catId,
    ma_nhom_nguyen_lieu: item.catId,
    ten_nhom_nguyen_lieu: item.catName,
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: item.giaGoc,
    gia_cuoi: item.giaCuoi,
    hinh_anh: item.img,
    sellers: [
      {
        ma_gian_hang: st.ma_gian_hang,
        ten_gian_hang: st.ten_gian_hang,
        vi_tri: st.vi_tri,
        gia_goc: item.giaGoc,
        gia_cuoi: item.giaCuoi,
        so_luong_ban: item.stock,
        don_vi_ban: item.donVi,
        tinh_trang: st.tinh_trang,
      },
    ],
  };
});

const dishes = [
  {
    id: 'MA01',
    ma_mon_an: 'MA01',
    ten_mon_an: 'Phở bò tái nạm',
    hinh_anh: 'https://images.unsplash.com/photo-1582878826629-29b7ad1cdc43?w=400',
    nguyen_lieu_ids: ['NL01', 'NL08'],
  },
  {
    id: 'MA02',
    ma_mon_an: 'MA02',
    ten_mon_an: 'Canh chua tôm nấu cà chua',
    hinh_anh: 'https://images.unsplash.com/photo-1565680018434-b513d5e5fd47?w=400',
    nguyen_lieu_ids: ['NL04', 'NL05', 'NL08'],
  },
  {
    id: 'MA03',
    ma_mon_an: 'MA03',
    ten_mon_an: 'Ba rọi kho tiêu ăn với rau luộc',
    hinh_anh: 'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=400',
    nguyen_lieu_ids: ['NL02', 'NL03', 'NL08'],
  },
];

const reviews = [
  {
    id: 'REV01',
    shopId: 'GH01',
    buyerId: 'BUYER_001',
    userName: 'Nguyễn Văn Người Mua',
    userAvatar: '',
    rating: 5,
    comment: 'Thịt bò tươi, cắt lát đều và đóng gói sạch sẽ.',
    images: [],
    isVerifiedPurchase: true,
  },
  {
    id: 'REV02',
    shopId: 'GH02',
    buyerId: 'BUYER_001',
    userName: 'Nguyễn Văn Người Mua',
    userAvatar: '',
    rating: 5,
    comment: 'Rau muống và cà chua bi rất tươi, giao nhanh trong sáng.',
    images: [],
    isVerifiedPurchase: true,
  },
  {
    id: 'REV03',
    shopId: 'GH03',
    buyerId: 'BUYER_001',
    userName: 'Nguyễn Văn Người Mua',
    userAvatar: '',
    rating: 5,
    comment: 'Tôm sú còn sống khỏe, cân đủ ký.',
    images: [],
    isVerifiedPurchase: true,
  },
];

function validateSeedData() {
  const counts = {
    users: demoUsers.length,
    markets: markets.length,
    stalls: stalls.length,
    categories: categories.length,
    ingredients: ingredients.length,
    dishes: dishes.length,
    reviews: reviews.length,
  };
  if (!demoUsers.every((u) => u.uid && u.email && u.role)) {
    throw new Error('Invalid user seed schema');
  }
  if (!ingredients.every((i) => i.id && i.categoryId && i.ten_nguyen_lieu)) {
    throw new Error('Invalid ingredient seed schema');
  }
  return counts;
}

function initAdminApp() {
  if (admin.apps.length > 0) return admin.app();

  const serviceAccountPath = path.resolve(__dirname, '..', 'serviceAccountKey.json');
  if (fs.existsSync(serviceAccountPath)) {
    const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
    return admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
      projectId: serviceAccount.project_id || projectId,
    });
  }

  if (process.env.GOOGLE_APPLICATION_CREDENTIALS || process.env.FIRESTORE_EMULATOR_HOST) {
    return admin.initializeApp({ projectId });
  }

  throw new Error(
    'Không tìm thấy serviceAccountKey.json ở thư mục gốc và chưa bật FIRESTORE_EMULATOR_HOST.\n' +
      `Hãy tải Service Account Key tại: https://console.firebase.google.com/project/${projectId}/settings/serviceaccounts/adminsdk\n` +
      'và lưu thành serviceAccountKey.json (đã được .gitignore) rồi chạy lại.'
  );
}

async function seedCollection(db, collectionName, items) {
  const batch = db.batch();
  const now = admin.firestore.FieldValue.serverTimestamp();
  for (const item of items) {
    const ref = db.collection(collectionName).doc(item.id);
    batch.set(ref, { ...item, updatedAt: now, createdAt: now }, { merge: true });
  }
  await batch.commit();
}

async function seedAuthUsers(db) {
  const auth = admin.auth();
  const now = admin.firestore.FieldValue.serverTimestamp();
  for (const u of demoUsers) {
    try {
      await auth.getUser(u.uid);
      await auth.updateUser(u.uid, {
        email: u.email,
        password: u.password,
        displayName: u.fullName,
      });
    } catch (err) {
      if (err.code === 'auth/user-not-found') {
        await auth.createUser({
          uid: u.uid,
          email: u.email,
          password: u.password,
          displayName: u.fullName,
        });
      } else {
        throw err;
      }
    }

    const { password, ...profile } = u;
    await db
      .collection('users')
      .doc(u.uid)
      .set({ ...profile, createdAt: now, updatedAt: now }, { merge: true });
  }
}

async function main() {
  const counts = validateSeedData();
  if (isDryRun) {
    console.log('✅ Dry-run kiểm tra schema dữ liệu mẫu DNGO thành công:', counts);
    return;
  }

  initAdminApp();
  const db = admin.firestore();

  await seedCollection(db, 'markets', markets);
  await seedCollection(db, 'stalls', stalls);
  await seedCollection(db, 'categories', categories);
  await seedCollection(db, 'ingredients', ingredients);
  await seedCollection(db, 'dishes', dishes);
  await seedCollection(db, 'reviews', reviews);

  if (!process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) {
    await seedAuthUsers(db);
  } else {
    // Khi chạy chỉ với Firestore Emulator mà không bật Auth Emulator, vẫn seed hồ sơ users.
    const batch = db.batch();
    const now = admin.firestore.FieldValue.serverTimestamp();
    for (const u of demoUsers) {
      const { password, ...profile } = u;
      batch.set(db.collection('users').doc(u.uid), { ...profile, createdAt: now, updatedAt: now }, { merge: true });
    }
    await batch.commit();
  }

  console.log('🔥 Seed Firebase Auth & Cloud Firestore cho project', projectId, 'thành công:', counts);
}

main().catch((err) => {
  console.error('❌ Seed thất bại:', err.message || err);
  process.exit(1);
});
