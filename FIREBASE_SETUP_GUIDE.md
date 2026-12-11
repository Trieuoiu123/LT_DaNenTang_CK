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
