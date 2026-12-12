# DNGO — Ứng dụng Đi Chợ Online Đa Nền Tảng (Flutter + Firebase + On-Device AI)

**DNGO** là ứng dụng đi chợ trực tuyến đa nền tảng (**Android / iOS / Web / Windows / macOS / Linux**) kết nối **Người mua**, **Tiểu thương / Gian hàng**, **Shipper giao hàng** và **Ban quản lý chợ truyền thống**, tích hợp **Trợ lý AI nấu ăn (Gemini 2.5 Flash)**, **Nhận diện nguyên liệu & Quét danh sách đi chợ On-Device AI (Google ML Kit)** và cơ chế **Offline-First Sync**.

---

## Tài liệu & Interactive Prototype (M1–M3)

| Hạng mục | Mô tả | Liên kết |
| --- | --- | --- |
| **Interactive Prototype** | Bản mẫu giao diện tương tác trực tiếp trên trình duyệt (HTML/CSS/JS thuần, đầy đủ các màn hình Buyer / AI Scanner / Seller / Admin & bộ mô phỏng Offline Sync) | [Mở Prototype tương tác (`docs/prototype/index.html`)](docs/prototype/index.html) |
| **Báo cáo M1** | Đề xuất dự án, Phân tích bài toán, User Stories, Yêu cầu chức năng/phi chức năng, User Flow & ERD Firestore | [`docs/REPORT_M1_PROPOSAL.md`](docs/REPORT_M1_PROPOSAL.md) |
| **Kiến trúc hệ thống (M2–M3)** | Clean Architecture, Dependency Rule, GetIt DI, On-Device ML Kit Pipeline & Offline Sync Engine | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |

---

## 1. Đề xuất dự án & Yêu cầu nghiệp vụ (Report 1 - M1)

### 1.1 Bài toán thực tế & Giải pháp
- **Vấn đề:** Người tiêu dùng hiện đại gặp khó khăn khi cân đối thời gian đi chợ truyền thống, thiếu thông tin minh bạch về giá tại từng sạp và thường mất thời gian lên thực đơn theo ngày. Tiểu thương chợ truyền thống chưa có công cụ quản lý tồn kho và nhận đơn trực tuyến gọn nhẹ.
- **Giải pháp DNGO:** Số hóa khu chợ địa phương theo từng **Khu vực → Chợ → Sạp hàng → Nguyên liệu**, kết hợp hai lớp AI:
  1. **On-Device AI (Google ML Kit):** Nhận diện nguyên liệu qua ảnh (`google_mlkit_image_labeling`) và bóc tách danh sách đi chợ viết tay/ảnh chụp hóa đơn (`google_mlkit_text_recognition`) hoàn toàn offline ngay trên thiết bị, không cần API key.
  2. **Trợ lý AI Nấu ăn:** Tư vấn thực đơn và gợi ý combo nguyên liệu bán trực tiếp tại các gian hàng trong chợ.

### 1.2 Phân quyền nghiệp vụ (4 vai trò)
1. **Người mua (`nguoi_mua`):**
   - Đăng nhập / Đăng ký / Quên mật khẩu (Firebase Auth `sendPasswordResetEmail`), tự động điều hướng theo vai trò.
   - Chọn khu vực / chợ, tìm kiếm & lọc nguyên liệu theo danh mục hoặc sạp hàng.
   - Sử dụng Trợ lý AI nấu ăn và Quét AI On-Device để tự động tìm nguyên liệu khớp & thêm vào giỏ.
   - Quản lý giỏ hàng (kể cả khi ngoại tuyến), đặt hàng, thanh toán COD / VNPay, theo dõi hành trình đơn hàng (`OrderTimelineWidget`) & hủy đơn hàng, đánh giá gian hàng, chat realtime với tiểu thương.
2. **Người bán (`nguoi_ban`):**
   - Xem Dashboard KPI doanh thu, đơn hàng mới, cảnh báo nguyên liệu sắp hết hàng (`< 10`).
   - Thêm / sửa / cập nhật tồn kho nguyên liệu tại gian hàng của mình.
   - Xác nhận / cập nhật trạng thái đơn hàng, xem hành trình đơn hàng và theo dõi thống kê doanh thu.
3. **Shipper (`shipper`):**
   - Lọc đơn chờ nhận theo chợ (`Chợ Bến Thành`, `Chợ Hàn`, `Chợ Bắc Mỹ An`).
   - Nhận đơn, tick checklist lấy hàng theo từng sạp, mở chỉ đường Google Maps, cập nhật đang giao / hoàn tất giao hàng kèm xác nhận thu COD hoặc báo cáo sự cố.
   - Theo dõi ví thu nhập phí ship, tiền COD đang giữ và gửi đối soát COD (`cod_settlements`).
4. **Quản lý chợ (`quan_ly_cho`):**
   - Giám sát tổng quan số sạp hàng, người bán, đơn hàng trong ngày và trạng thái chợ.
   - **Duyệt tài khoản Người bán / Shipper** chờ phê duyệt (`approved: false`) trước khi cấp quyền hoạt động.
   - Quản lý sơ đồ mặt bằng chợ tương tác (`flutter_map`), cấp phát / chỉnh sửa vị trí sạp và danh sách tiểu thương.
   - **Thu thuế gian hàng hàng tháng**, lưu lịch sử hóa đơn (`tax_receipts`), **xuất báo cáo CSV (UTF-8 BOM)** và ghi nhận **Sổ chợ thu chi** (`market_ledger`).

---

## 2. Kiến trúc hệ thống & Cơ sở dữ liệu (Report 2 - M2)

### 2.1 Clean Architecture & Dependency Injection (`get_it`)
Mỗi module tính năng (`auth`, `buyer/cart`, `buyer/ingredient`, `buyer/order`, `buyer/review`, `buyer/home`, `buyer/ai_scanner`, `chat`, `shipper`, `admin/tax_ledger`) được tổ chức tách biệt thành 3 tầng:
- **`domain/`**: Thuần Dart (`entities`, `repositories` interface, `usecases`), **không** phụ thuộc `flutter`, `cloud_firestore`, `firebase_auth`, `sqflite` hay `dio`.
- **`data/`**: `datasources` (Firebase / ML Kit / Local SQLite / REST fallback), `models` (DTO chuyển đổi Firestore/JSON), và `repositories` implementation.
- **`presentation/`**: `screen` / `widgets` và `cubit` (`flutter_bloc`), chỉ tương tác thông qua Domain UseCases và Entities.
- Toàn bộ phụ thuộc được đăng ký tập trung tại `lib/core/dependency/injection.dart` bằng `GetIt`.

### 2.2 Firebase Authentication & Cloud Firestore
- **Project ID:** `dngo-market-app` (`lib/firebase_options.dart`, `android/app/google-services.json`).
- **Firestore Collections:** `users`, `markets` (3 chợ), `stalls` (6 gian hàng), `categories` (5 danh mục), `ingredients` (65 nguyên liệu thực tế), `dishes` (20 công thức món ăn), `carts/{uid}/items`, `orders` (kèm `timeline` & `codAmount`), `reviews`, `cod_settlements`, `tax_receipts`, `market_ledger`, `chat_sessions/{id}/messages`, `chat_rooms/{roomId}/messages`.
- **Bảo mật (`firestore.rules`):** Áp dụng RBAC chặt chẽ theo `users/{uid}.role` & `approved` (`isOwner`, `isSeller`, `isShipper`, `isAdmin`) và deploy Firestore Composite Indexes (`firestore.indexes.json`).
- **CI/CD (`.github/workflows/ci.yml`):** Tự động chạy `flutter analyze`, `flutter test`, kiểm tra cú pháp `mock_server.js` và `functions/index.js` trên mỗi push/PR vào `main`.

---

## 3. AI On-Device, Offline Sync & Automated Tests (Report 3 - M3)

### 3.1 On-Device AI (`lib/feature/buyer/ai_scanner/`)
- Tích hợp **Google ML Kit** (`google_mlkit_image_labeling` + `google_mlkit_text_recognition`) qua nền tảng trừu tượng `MlKitVisionEngine` (conditional import `io` / `stub` đảm bảo biên dịch sạch trên Android, iOS, Desktop và Flutter Web).
- Kết hợp `IngredientSemanticMatcher` (từ điển ngữ nghĩa thực phẩm Anh–Việt + chuẩn hóa dấu tiếng Việt + bóc tách số lượng/đơn vị OCR) đối chiếu trực tiếp với kho nguyên liệu trong `IngredientRepository` (cả online lẫn offline cache).

### 3.2 Cơ chế Offline-First Sync (`lib/core/offline/`)
- **Lưu trữ cục bộ:** `LocalDatabaseService` sử dụng SQLite (`sqflite`) với 3 bảng `cache_records`, `cart_local`, `sync_queue` trên Mobile/Desktop và `SharedPreferences` trên Web; kết hợp Cloud Firestore Offline Persistence (`persistenceEnabled: true`).
- **Giám sát mạng & Đồng bộ tự động:** `ConnectivityServiceImpl` (`connectivity_plus`) kích hoạt `SyncManager` tự động đẩy hàng đợi `sync_queue` (hỗ trợ `cart`, `review`, `order_cancel`, `chat_message`, tối đa 3 lần retry) và giải quyết xung đột bằng `ConflictResolver` (`lastWriteWins` / `serverWins` / `clientWins`).
- **UI phản hồi:** `OfflineStatusBanner` hiển thị realtime trạng thái ngoại tuyến, số thao tác chờ đồng bộ và nút đồng bộ thủ công ngay trên thanh đầu ứng dụng.

---

## 4. Hướng dẫn cài đặt, kiểm thử & build

```bash
# 1. Cài đặt dependencies
flutter pub get

# 2. Kiểm tra phân tích tĩnh (0 errors, 0 warnings)
flutter analyze

# 3. Chạy toàn bộ Automated Tests (Unit + Widget + Integration E2E)
flutter test

# 4. Chạy ứng dụng trên các nền tảng
flutter run -d chrome --web-port=5555   # Web
flutter run -d windows                  # Windows (cần Visual Studio Desktop C++)
flutter run -d macos                    # macOS (chạy trên macOS + Xcode)
flutter run -d linux                    # Linux (chạy trên Linux + GTK3/SQLite3/libsecret)
flutter run -d android                  # Android
flutter run -d ios                      # iOS (chạy trên macOS + Xcode)

# 5. Build production
flutter build web --no-tree-shake-icons
flutter build windows
flutter build apk --release
```

### Lưu ý cấu hình theo từng nền tảng
- **Windows:** Yêu cầu cài Visual Studio kèm workload **Desktop development with C++**. `LocalDatabaseService` tự động khởi tạo `sqflite_common_ffi`.
- **Linux:** Cài thư viện hệ thống `sudo apt-get install -y libsecret-1-dev libjsoncpp-dev libsqlite3-dev` trước khi build. Firebase native SDK chưa hỗ trợ Linux nên app tự động chạy ở chế độ REST/Offline fallback.
- **iOS / macOS:** Bundle ID thống nhất là `com.dngo.app` (iOS deployment target `15.5`, macOS `12.0`). Nếu cần cấu hình Firebase native riêng bằng file `GoogleService-Info.plist`, chạy `flutterfire configure` trên máy macOS.
