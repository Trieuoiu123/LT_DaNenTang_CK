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
    so_san_pham: 3,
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
    so_san_pham: 3,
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
    so_san_pham: 2,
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
    ten_nhom_nguyen_lieu: 'Thịt tươi sống',
    hinh_anh: 'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=300',
    so_nguyen_lieu: 2,
  },
  {
    id: 'CAT02',
    ma_nhom_nguyen_lieu: 'CAT02',
    ten_nhom_nguyen_lieu: 'Rau củ quả',
    hinh_anh: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=300',
    so_nguyen_lieu: 2,
  },
  {
    id: 'CAT03',
    ma_nhom_nguyen_lieu: 'CAT03',
    ten_nhom_nguyen_lieu: 'Hải sản tươi sống',
    hinh_anh: 'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?w=300',
    so_nguyen_lieu: 2,
  },
  {
    id: 'CAT04',
    ma_nhom_nguyen_lieu: 'CAT04',
    ten_nhom_nguyen_lieu: 'Trái cây tươi',
    hinh_anh: 'https://images.unsplash.com/photo-1619566636858-adf3ef46400b?w=300',
    so_nguyen_lieu: 1,
  },
  {
    id: 'CAT05',
    ma_nhom_nguyen_lieu: 'CAT05',
    ten_nhom_nguyen_lieu: 'Gia vị & Đồ khô',
    hinh_anh: 'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?w=300',
    so_nguyen_lieu: 1,
  },
];

const ingredients = [
  {
    id: 'NL01',
    ma_nguyen_lieu: 'NL01',
    ten_nguyen_lieu: 'Thịt ba chỉ bò Úc',
    don_vi: 'Kg',
    categoryId: 'CAT01',
    ma_nhom_nguyen_lieu: 'CAT01',
    ten_nhom_nguyen_lieu: 'Thịt tươi sống',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 220000,
    gia_cuoi: 220000,
    hinh_anh: 'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH01',
        ten_gian_hang: 'Sạp Thịt Cô Ba',
        vi_tri: 'Khu A - Số 12',
        gia_goc: 220000,
        gia_cuoi: 220000,
        so_luong_ban: 50,
        don_vi_ban: 'Kg',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL02',
    ma_nguyen_lieu: 'NL02',
    ten_nguyen_lieu: 'Thịt heo ba rọi rút sườn',
    don_vi: 'Kg',
    categoryId: 'CAT01',
    ma_nhom_nguyen_lieu: 'CAT01',
    ten_nhom_nguyen_lieu: 'Thịt tươi sống',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 140000,
    gia_cuoi: 133000,
    hinh_anh: 'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH01',
        ten_gian_hang: 'Sạp Thịt Cô Ba',
        vi_tri: 'Khu A - Số 12',
        gia_goc: 140000,
        gia_cuoi: 133000,
        so_luong_ban: 30,
        don_vi_ban: 'Kg',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL03',
    ma_nguyen_lieu: 'NL03',
    ten_nguyen_lieu: 'Rau muống hạt sạch',
    don_vi: 'Bó',
    categoryId: 'CAT02',
    ma_nhom_nguyen_lieu: 'CAT02',
    ten_nhom_nguyen_lieu: 'Rau củ quả',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 15000,
    gia_cuoi: 15000,
    hinh_anh: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH02',
        ten_gian_hang: 'Vựa Rau Sạch Chú Bảy',
        vi_tri: 'Khu B - Số 05',
        gia_goc: 15000,
        gia_cuoi: 15000,
        so_luong_ban: 100,
        don_vi_ban: 'Bó',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL04',
    ma_nguyen_lieu: 'NL04',
    ten_nguyen_lieu: 'Cà chua bi Đà Lạt',
    don_vi: 'Kg',
    categoryId: 'CAT02',
    ma_nhom_nguyen_lieu: 'CAT02',
    ten_nhom_nguyen_lieu: 'Rau củ quả',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 35000,
    gia_cuoi: 35000,
    hinh_anh: 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH02',
        ten_gian_hang: 'Vựa Rau Sạch Chú Bảy',
        vi_tri: 'Khu B - Số 05',
        gia_goc: 35000,
        gia_cuoi: 35000,
        so_luong_ban: 60,
        don_vi_ban: 'Kg',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL05',
    ma_nguyen_lieu: 'NL05',
    ten_nguyen_lieu: 'Tôm sú sống tự nhiên',
    don_vi: 'Kg',
    categoryId: 'CAT03',
    ma_nhom_nguyen_lieu: 'CAT03',
    ten_nhom_nguyen_lieu: 'Hải sản tươi sống',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 250000,
    gia_cuoi: 237500,
    hinh_anh: 'https://images.unsplash.com/photo-1565680018434-b513d5e5fd47?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH03',
        ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương',
        vi_tri: 'Khu C - Số 01',
        gia_goc: 250000,
        gia_cuoi: 237500,
        so_luong_ban: 20,
        don_vi_ban: 'Kg',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL06',
    ma_nguyen_lieu: 'NL06',
    ten_nguyen_lieu: 'Cá hồi Na Uy phi lê',
    don_vi: 'Kg',
    categoryId: 'CAT03',
    ma_nhom_nguyen_lieu: 'CAT03',
    ten_nhom_nguyen_lieu: 'Hải sản tươi sống',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 380000,
    gia_cuoi: 380000,
    hinh_anh: 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH03',
        ten_gian_hang: 'Hải Sản Tươi Sống Đại Dương',
        vi_tri: 'Khu C - Số 01',
        gia_goc: 380000,
        gia_cuoi: 380000,
        so_luong_ban: 10,
        don_vi_ban: 'Kg',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL07',
    ma_nguyen_lieu: 'NL07',
    ten_nguyen_lieu: 'Xoài cát Hòa Lộc',
    don_vi: 'Kg',
    categoryId: 'CAT04',
    ma_nhom_nguyen_lieu: 'CAT04',
    ten_nhom_nguyen_lieu: 'Trái cây tươi',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 80000,
    gia_cuoi: 80000,
    hinh_anh: 'https://images.unsplash.com/photo-1501746877-14782df58970?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH02',
        ten_gian_hang: 'Vựa Rau Sạch Chú Bảy',
        vi_tri: 'Khu B - Số 05',
        gia_goc: 80000,
        gia_cuoi: 80000,
        so_luong_ban: 40,
        don_vi_ban: 'Kg',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
  {
    id: 'NL08',
    ma_nguyen_lieu: 'NL08',
    ten_nguyen_lieu: 'Nước mắm Phú Quốc 35 độ',
    don_vi: 'Chai',
    categoryId: 'CAT05',
    ma_nhom_nguyen_lieu: 'CAT05',
    ten_nhom_nguyen_lieu: 'Gia vị & Đồ khô',
    sellerId: 'SELLER_001',
    so_gian_hang: 1,
    gia_goc: 45000,
    gia_cuoi: 45000,
    hinh_anh: 'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?w=400',
    sellers: [
      {
        ma_gian_hang: 'GH01',
        ten_gian_hang: 'Sạp Thịt Cô Ba',
        vi_tri: 'Khu A - Số 12',
        gia_goc: 45000,
        gia_cuoi: 45000,
        so_luong_ban: 60,
        don_vi_ban: 'Chai',
        tinh_trang: 'dang_mo_cua',
      },
    ],
  },
];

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
