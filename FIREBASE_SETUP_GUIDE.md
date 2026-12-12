# Hướng dẫn cấu hình Firebase, AI Proxy (Gemini 2.5 Flash) & Chạy Test cho DNGO

## 1. Dự án Firebase đã được cấu hình sẵn (`dngo-market-app`)
Dự án đã được liên kết sẵn với Firebase Project **`dngo-market-app`** (gói Spark):
- File cấu hình đa nền tảng: `lib/firebase_options.dart` (hỗ trợ Android, iOS, macOS, Windows, Web và ghi đè qua `--dart-define`; trên Linux tự động bỏ qua Firebase native để chạy chế độ offline/REST fallback).
- File cấu hình Android native: `android/app/google-services.json`.
- Để tạo `GoogleService-Info.plist` riêng cho iOS/macOS (khi build trên macOS), có thể chạy:
  ```bash
  flutterfire configure --project=dngo-market-app --ios-bundle-id=com.dngo.app --macos-bundle-id=com.dngo.app
  ```
- File cấu hình Firebase CLI: `.firebaserc` & `firebase.json`.
- Cloud Firestore database `(default)` đã được khởi tạo cùng `firestore.rules` (RBAC cho 3 vai trò `nguoi_mua`, `nguoi_ban`, `quan_ly_cho`) và `firestore.indexes.json`.

## 2. Hai thao tác 1-click trên Firebase Console để dùng Auth & Seed dữ liệu thật
1. **Bật Email/Password Sign-in:**
   Mở https://console.firebase.google.com/project/dngo-market-app/authentication/providers → chọn **Email/Password** → bật **Enable** → **Save**.
2. **Nạp dữ liệu mẫu & 3 tài khoản demo lên Firestore + Auth:**
   - Tải **Service Account Key** (JSON) tại https://console.firebase.google.com/project/dngo-market-app/settings/serviceaccounts/adminsdk và lưu thành `serviceAccountKey.json` ở thư mục gốc dự án (file này đã nằm trong `.gitignore`).
   - Chạy lệnh:
     ```bash
     node scripts/seed_firestore.js
     ```
   - Tài khoản demo sau khi seed (`Dngo@123456`):
     - `nguoimua@dngo.local` (hoặc `nguoimua`) → Người mua (`nguoi_mua`)
     - `nguoiban@dngo.local` (hoặc `nguoiban`) → Người bán (`nguoi_ban`)
     - `admin@dngo.local` (hoặc `admin`) → Quản lý chợ (`quan_ly_cho`)

## 3. Chạy AI Assistant Proxy (`gemini-2.5-flash`) ở chế độ Spark (Miễn phí)
`GEMINI_API_KEY` được lưu an toàn trong `.env` và `functions/.secret.local` (đã thêm vào `.gitignore`, không commit lên Git).
1. Khởi chạy local server đóng vai trò AI Proxy gọi `gemini-2.5-flash`:
   ```bash
   node mock_server.js
   ```
2. Chạy ứng dụng Flutter (trên Android Emulator/thiết bị hoặc Web):
   ```bash
   flutter run
   ```
   > Lưu ý: Trên Android Emulator, nếu dùng local proxy hãy truyền `--dart-define=BASE_URL=http://10.0.2.2:8000/api`.
   > Nếu sau này nâng lên gói Blaze, có thể deploy `functions/index.js` bằng `firebase deploy --only functions` và truyền `--dart-define=AI_PROXY_URL=https://asia-southeast1-dngo-market-app.cloudfunctions.net/aiChat`.

## 4. Chạy bộ Automated Tests (Unit, Widget, Integration)
```bash
# Kiểm tra phân tích tĩnh
flutter analyze --no-pub lib test integration_test

# Chạy toàn bộ Unit Tests, Widget Tests & E2E Flow Tests
flutter test

# Chạy Integration Test trên thiết bị Android/Emulator đã kết nối
flutter test integration_test/app_e2e_test.dart
```

## 5. Bảo mật & triển khai production
1. **Deploy Firestore & Storage Rules:**
   ```bash
   firebase deploy --only firestore:rules,storage
   ```
2. **Quy trình phê duyệt tài khoản Người bán / Shipper:**
   - Khi tự đăng ký với vai trò `nguoi_ban` hoặc `shipper`, tài khoản sẽ được tạo với trường `approved: false` và chưa thể đăng nhập cho tới khi được phê duyệt.
   - Ban quản lý chợ (`quan_ly_cho`) vào màn hình **Duyệt tài khoản** trên ứng dụng để **Duyệt** (`approved: true`) hoặc **Từ chối** (chuyển về `nguoi_mua`).
   - Sau khi duyệt tài khoản Người bán mới, quản lý chợ cần gán `ownerId` trên document gian hàng (`stalls/{stallId}`) tương ứng cho UID người bán đó.
3. **Đặt hàng nguyên tử trên server (`placeOrder` - gói Blaze):**
   - Khi nâng cấp lên gói Blaze và deploy `functions/index.js`, truyền thêm `--dart-define=ORDER_API_URL=https://asia-southeast1-dngo-market-app.cloudfunctions.net/placeOrder` để đặt hàng qua Cloud Function (tự đọc giá & trừ tồn kho bằng Firestore Transaction).
   - Ở chế độ Spark (chưa truyền `ORDER_API_URL`), client sẽ tự đọc lại giá và kiểm tra tồn kho mới nhất từ Firestore trước khi tạo đơn hàng.
4. **Cloud Function `aiChat`:**
   - Đã bật bắt buộc xác thực Firebase ID Token (`Authorization: Bearer <idToken>`), kiểm tra quyền sở hữu `conversation_id` và giới hạn tần suất (rate-limit) theo từng `uid`.
5. **Chạy `mock_server.js` an toàn (chỉ cho dev):**
   - `mock_server.js` mặc định chỉ lắng nghe trên `127.0.0.1` và chặn khởi chạy nếu `NODE_ENV=production`. Khi cần test từ thiết bị Android/iOS thật trong mạng LAN, truyền `HOST=0.0.0.0 node mock_server.js`.
6. **Chạy `test_vnpay.py`:**
   - Không lưu mật khẩu trong mã nguồn; cấu hình biến môi trường `DNGO_TEST_USERNAME`, `DNGO_TEST_PASSWORD` (và tùy chọn `DNGO_API_BASE_URL`) trước khi chạy.
