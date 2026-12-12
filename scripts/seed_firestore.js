/**
 * Script nạp dữ liệu mẫu (markets, stalls, categories, dish_categories, ingredients, dishes, reviews, orders, tax_receipts, market_ledger)
 * và 4 tài khoản demo (nguoi_mua, nguoi_ban, quan_ly_cho, shipper) lên Firebase Auth + Firestore.
 *
 * Cách dùng:
 *   1. Kiểm tra schema & tính duy nhất của ảnh: node scripts/seed_firestore.js --dry-run
 *   2. Seed lên Firestore Emulator:              FIRESTORE_EMULATOR_HOST=localhost:8080 node scripts/seed_firestore.js
 *   3. Seed lên Firebase Project thật:           Đặt file serviceAccountKey.json ở thư mục gốc rồi chạy:
 *                                                node scripts/seed_firestore.js
 */
const fs = require('fs');
const path = require('path');
const admin = require('../functions/node_modules/firebase-admin');
const {
  stalls,
  categories,
  dishCategories,
  ingredients,
  dishes,
  validateUniqueCatalogImages,
} = require('./catalog_data');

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
  {
    uid: 'SHIPPER_001',
    username: 'shipper',
    email: 'shipper@dngo.local',
    password: process.env.DNGO_DEMO_PASSWORD || 'Dngo@123456',
    fullName: 'Phạm Vĩnh Tường',
    role: 'shipper',
    phone: '0907654321',
    address: 'Khu điều phối giao hàng Chợ Bến Thành, Quận 1, TP.HCM',
    gender: 'M',
    marketId: 'C01',
  },
];

const markets = [
  {
    id: 'C01',
    ma_cho: 'C01',
    ten_cho: 'Chợ Bến Thành',
    dia_chi: 'Phường Bến Thành, Quận 1, TP.HCM',
    mo_ta: 'Chợ truyền thống trung tâm Quận 1 với đầy đủ mặt hàng tươi sống.',
    so_gian_hang: 4,
  },
  {
    id: 'DN01',
    ma_cho: 'DN01',
    ten_cho: 'Chợ Hàn',
    dia_chi: '119 Trần Phú, Hải Châu, Đà Nẵng',
    mo_ta: 'Chợ đầu mối nông sản & hải sản tươi sống trung tâm Đà Nẵng.',
    so_gian_hang: 1,
  },
  {
    id: 'DN02',
    ma_cho: 'DN02',
    ten_cho: 'Chợ Bắc Mỹ An',
    dia_chi: 'Ngũ Hành Sơn, Đà Nẵng',
    mo_ta: 'Chợ dân sinh sầm uất phục vụ khu vực ven biển.',
    so_gian_hang: 1,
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

const nowIso = new Date().toISOString();
const orders = [
  {
    id: 'ORD001',
    orderId: 'ORD001',
    buyerId: 'BUYER_001',
    buyerName: 'Nguyễn Văn Người Mua',
    buyerPhone: '0912345678',
    sellerIds: ['SELLER_001'],
    stallIds: ['GH01', 'GH02'],
    pickedUpStallIds: [],
    marketId: 'C01',
    marketName: 'Chợ Bến Thành',
    shopName: 'Sạp Thịt Cô Ba',
    status: 'da_xac_nhan',
    paymentMethod: 'tien_mat',
    paymentStatus: 'chua_thanh_toan',
    codAmount: 254000,
    codCollected: false,
    codSettled: false,
    deliveryFee: 15000,
    deliveryAddress: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM',
    totalAmount: 254000,
    items: [
      {
        ingredientId: 'NL01',
        stallId: 'GH01',
        stallName: 'Sạp Thịt Cô Ba',
        ingredientName: 'Thịt ba chỉ bò Úc',
        quantity: 1,
        price: 220000,
        unit: 'Kg',
        imageUrl: 'assets/img/catalog/grocery-ba-bo.jpg',
      },
      {
        ingredientId: 'NL04',
        stallId: 'GH02',
        stallName: 'Vựa Rau Sạch Chú Bảy',
        ingredientName: 'Cà chua bi Đà Lạt',
        quantity: 1,
        price: 34000,
        unit: 'Kg',
        imageUrl: 'assets/img/catalog/pantry-10.jpg',
      },
    ],
    timeline: [
      {
        id: 'evt_ord001_placed',
        kind: 'placed',
        title: 'Người mua đã đặt đơn',
        status: 'cho_xac_nhan',
        actorRole: 'buyer',
        timestamp: nowIso,
        note: '',
      },
      {
        id: 'evt_ord001_confirmed',
        kind: 'confirmed',
        title: 'Tiểu thương đã xác nhận',
        status: 'da_xac_nhan',
        actorRole: 'seller',
        timestamp: nowIso,
        note: 'Đang đóng gói nguyên liệu tươi',
      },
    ],
  },
  {
    id: 'ORD002',
    orderId: 'ORD002',
    buyerId: 'BUYER_001',
    buyerName: 'Nguyễn Văn Người Mua',
    buyerPhone: '0912345678',
    sellerIds: ['SELLER_001'],
    stallIds: ['GH03'],
    pickedUpStallIds: ['GH03'],
    marketId: 'C01',
    marketName: 'Chợ Bến Thành',
    shopName: 'Hải Sản Tươi Sống Đại Dương',
    shipperId: 'SHIPPER_001',
    shipperName: 'Phạm Vĩnh Tường',
    shipperPhone: '0907654321',
    status: 'da_giao',
    paymentMethod: 'tien_mat',
    paymentStatus: 'da_thanh_toan',
    codAmount: 237500,
    codCollected: true,
    codSettled: false,
    deliveryFee: 15000,
    deliveryAddress: '123 Đường Hai Bà Trưng, Quận 1, TP.HCM',
    totalAmount: 237500,
    items: [
      {
        ingredientId: 'NL05',
        stallId: 'GH03',
        stallName: 'Hải Sản Tươi Sống Đại Dương',
        ingredientName: 'Tôm sú sống tự nhiên',
        quantity: 1,
        price: 237500,
        unit: 'Kg',
        imageUrl: 'assets/img/catalog/grocery-nl05.jpg',
      },
    ],
    timeline: [
      {
        id: 'evt_ord002_placed',
        kind: 'placed',
        title: 'Người mua đã đặt đơn',
        status: 'cho_xac_nhan',
        actorRole: 'buyer',
        timestamp: nowIso,
        note: '',
      },
      {
        id: 'evt_ord002_delivered',
        kind: 'delivered',
        title: 'Đã giao hàng thành công',
        status: 'da_giao',
        actorRole: 'shipper',
        timestamp: nowIso,
        note: 'Đã thu tiền mặt COD',
      },
    ],
  },
];

const currentMonth = `${new Date().getFullYear()}-${String(new Date().getMonth() + 1).padStart(2, '0')}`;
const taxReceipts = [
  {
    id: `HD-${currentMonth.replace('-', '')}-GH01`,
    receiptId: `HD-${currentMonth.replace('-', '')}-GH01`,
    stallId: 'GH01',
    stallCode: 'A-12',
    stallName: 'Sạp Thịt Cô Ba',
    ownerName: 'Trần Thị Người Bán',
    month: currentMonth,
    amount: 600000,
    paymentMethod: 'Chuyển khoản',
    collectorName: 'Ban Quản Lý Chợ Bến Thành',
    note: 'Thu đúng hạn đầu tháng',
    createdAt: nowIso,
  },
  {
    id: `HD-${currentMonth.replace('-', '')}-GH04`,
    receiptId: `HD-${currentMonth.replace('-', '')}-GH04`,
    stallId: 'GH04',
    stallCode: 'D-03',
    stallName: 'Tạp Hóa & Gia Vị Bà Tư',
    ownerName: 'Phạm Thị Tư',
    month: currentMonth,
    amount: 400000,
    paymentMethod: 'Tiền mặt',
    collectorName: 'Ban Quản Lý Chợ Bến Thành',
    note: '',
    createdAt: nowIso,
  },
];

const marketLedger = [
  {
    id: 'LED001',
    title: 'Thu thuế mặt bằng Sạp Thịt Cô Ba',
    category: 'Thuế mặt bằng',
    amount: 600000,
    isIncome: true,
    note: 'Chuyển khoản',
    createdBy: 'Ban Quản Lý Chợ Bến Thành',
    createdAt: nowIso,
  },
  {
    id: 'LED002',
    title: 'Thu thuế mặt bằng Tạp Hóa Bà Tư',
    category: 'Thuế mặt bằng',
    amount: 400000,
    isIncome: true,
    note: 'Tiền mặt',
    createdBy: 'Ban Quản Lý Chợ Bến Thành',
    createdAt: nowIso,
  },
  {
    id: 'LED003',
    title: 'Chi phí vệ sinh & điện nước khu A-D',
    category: 'Vận hành chợ',
    amount: 350000,
    isIncome: false,
    note: 'Định kỳ tuần 1',
    createdBy: 'Ban Quản Lý Chợ Bến Thành',
    createdAt: nowIso,
  },
];

function validateSeedData() {
  validateUniqueCatalogImages(path.resolve(__dirname, '..'));
  const counts = {
    users: demoUsers.length,
    markets: markets.length,
    stalls: stalls.length,
    categories: categories.length,
    dishCategories: dishCategories.length,
    ingredients: ingredients.length,
    dishes: dishes.length,
    reviews: reviews.length,
    orders: orders.length,
    taxReceipts: taxReceipts.length,
    marketLedger: marketLedger.length,
  };
  if (!demoUsers.every((u) => u.uid && u.email && u.role)) {
    throw new Error('Invalid user seed schema');
  }
  if (!ingredients.every((i) => i.id && i.categoryId && i.ten_nguyen_lieu)) {
    throw new Error('Invalid ingredient seed schema');
  }
  if (!dishes.every((d) => d.id && d.ten_mon_an && Array.isArray(d.nguyen_lieu))) {
    throw new Error('Invalid dish seed schema');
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
  const chunkSize = 400;
  for (let i = 0; i < items.length; i += chunkSize) {
    const chunk = items.slice(i, i + chunkSize);
    const batch = db.batch();
    const now = admin.firestore.FieldValue.serverTimestamp();
    for (const item of chunk) {
      const ref = db.collection(collectionName).doc(item.id);
      batch.set(ref, { ...item, updatedAt: now, createdAt: now }, { merge: true });
    }
    await batch.commit();
  }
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
      .set({ ...profile, approved: true, createdAt: now, updatedAt: now }, { merge: true });
  }
}

async function main() {
  const counts = validateSeedData();
  if (isDryRun) {
    console.log('✅ Dry-run kiểm tra schema & ảnh duy nhất DNGO thành công:', counts);
    return;
  }

  initAdminApp();
  const db = admin.firestore();

  await seedCollection(db, 'markets', markets);
  await seedCollection(db, 'stalls', stalls);
  await seedCollection(db, 'categories', categories);
  await seedCollection(db, 'dish_categories', dishCategories);
  await seedCollection(db, 'ingredients', ingredients);
  await seedCollection(db, 'dishes', dishes);
  await seedCollection(db, 'reviews', reviews);
  await seedCollection(db, 'orders', orders);
  await seedCollection(db, 'tax_receipts', taxReceipts);
  await seedCollection(db, 'market_ledger', marketLedger);

  if (!process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) {
    await seedAuthUsers(db);
  } else {
    const batch = db.batch();
    const now = admin.firestore.FieldValue.serverTimestamp();
    for (const u of demoUsers) {
      const { password, ...profile } = u;
      batch.set(db.collection('users').doc(u.uid), { ...profile, approved: true, createdAt: now, updatedAt: now }, { merge: true });
    }
    await batch.commit();
  }

  console.log('🔥 Seed Firebase Auth & Cloud Firestore cho project', projectId, 'thành công:', counts);
}

main().catch((err) => {
  console.error('❌ Seed thất bại:', err.message || err);
  process.exit(1);
});
