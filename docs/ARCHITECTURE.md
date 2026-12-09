# Kiến trúc Hệ thống & Thiết kế Kỹ thuật DNGO (M2 & M3)

## 1. Clean Architecture & Dependency Rule

DNGO áp dụng mô hình **Feature-First Clean Architecture** kết hợp `BLoC/Cubit` cho tầng giao diện và `GetIt` cho Dependency Injection (`lib/core/dependency/injection.dart`).

```mermaid
flowchart LR
    subgraph Presentation["Presentation Layer (UI & Cubit)"]
        Screens["Screens / Pages & Widgets"]
        Cubits["BLoC / Cubit & States"]
        Screens --> Cubits
    end

    subgraph Domain["Domain Layer (Pure Dart - Zero Framework Imports)"]
        UseCases["UseCases"]
        RepoInterfaces["Repository Interfaces"]
        Entities["Domain Entities"]
        UseCases --> RepoInterfaces
        RepoInterfaces --> Entities
    end

    subgraph Data["Data Layer (Implementations & Adapters)"]
        RepoImpl["Repository Implementations"]
        RemoteDS["Remote DataSources (Firebase Auth, Firestore, AI Backend)"]
        LocalDS["Local DataSources (SQLite sqflite, SharedPreferences)"]
        VisionDS["On-Device AI (Google ML Kit Engine & Semantic Matcher)"]
        RepoImpl --> RemoteDS
        RepoImpl --> LocalDS
        RepoImpl --> VisionDS
    end

    Cubits --> UseCases
    RepoImpl -. "implements" .-> RepoInterfaces
```

### Quy tắc phụ thuộc (Dependency Rule)
1. **`domain/`** chỉ sử dụng Dart chuẩn (cùng `UseCase` interface trong `lib/core/usecase/usecase.dart`), tuyệt đối không import `flutter`, `cloud_firestore`, `firebase_auth`, `dio`, `sqflite` hay `google_mlkit_*`.
2. **`presentation/`** chỉ giao tiếp với `Cubits` và `UseCases`; không gọi trực tiếp `FirebaseFirestore.instance` hay `FirebaseAuth.instance`.
3. **`data/`** thực thi các hợp đồng `abstract interface class` ở `domain/`, đồng bộ giữa Firebase Remote DataSource, Local SQLite Cache và ML Kit Engine.

---

## 2. Cơ chế Offline-First & Đồng bộ Xung đột (`lib/core/offline/`)

```mermaid
stateDiagram-v2
    [*] --> Online : "ConnectivityService = true"
    [*] --> Offline : "ConnectivityService = false"

    Online --> Offline : "Mất kết nối mạng"
    Offline --> OfflineWrite : "Thao tác Giỏ hàng / Hủy đơn / Chat"
    OfflineWrite --> Offline : "Lưu cart_local & sync_queue (status = pending)"

    Offline --> Syncing : "Có kết nối trở lại (onConnectivityChanged)"
    Syncing --> ConflictCheck : "Đọc payload mới nhất từ Firestore"
    ConflictCheck --> Synced : "ConflictResolver (Last-Write-Wins) -> Thành công & xóa hàng đợi"
    ConflictCheck --> RetryLater : "Lỗi mạng -> retry_count++ (tối đa 3 lần)"
    RetryLater --> Syncing : "Lần sync kế tiếp"
    Synced --> Online
```

### Các thực thể được đồng bộ qua `SyncManager`
- `cart`: Thêm / cập nhật số lượng / xóa mặt hàng trong giỏ (`lastWriteWins` dựa trên `clientUpdatedAt` và Firestore `updatedAt`).
- `review`: Gửi đánh giá gian hàng xếp hàng khi ngoại tuyến.
- `order_cancel`: Hủy đơn hàng ở trạng thái chờ xác nhận khi mất mạng.
- `chat_message`: Xếp hàng tin nhắn gửi tới tiểu thương và tự đẩy lên `chat_rooms/{roomId}/messages` ngay khi có mạng.

---

## 3. Pipeline On-Device AI với Google ML Kit (`lib/feature/buyer/ai_scanner/`)

```mermaid
flowchart TD
    Input["Ảnh thực phẩm / Chụp danh sách / Nhập văn bản OCR"] --> Mode{"Chế độ quét"}
    Mode -- "Image Labeling" --> MLKitLabel["Google ML Kit ImageLabeler (threshold 0.45)"]
    Mode -- "Receipt / List OCR" --> MLKitOCR["Google ML Kit TextRecognizer (Script Latin)"]
    Mode -- "Web / Desktop Fallback" --> StubEngine["Dart On-Device Fallback Engine"]

    MLKitLabel --> Matcher["IngredientSemanticMatcher (Từ điển EN->VI + Bỏ dấu + Tách lượng)"]
    MLKitOCR --> Matcher
    StubEngine --> Matcher

    Matcher --> Repo["IngredientRepository.getIngredients() (Firestore / SQLite Cache)"]
    Repo --> Result["Danh sách nguyên liệu khớp kèm % độ tin cậy"]
    Result --> Action["Thêm nhanh vào Giỏ hàng (AddToCartUseCase) + Lưu lịch sử SQLite"]
```

- **Đa nền tảng an toàn (`dart.library.io` conditional import):**
  - `mlkit_vision_engine_io.dart` chạy Google ML Kit native trên Android/iOS (không cần API key, hoạt động 100% offline).
  - `mlkit_vision_engine_stub.dart` đảm bảo `flutter build web` và unit test trên Desktop chạy sạch không bị lỗi thư viện C++/native.

---

## 4. Vòng đời 4 Vai trò, Order Activity Timeline & Tài chính Quản lý Chợ

- **Order Activity Timeline (`OrderTimelineBuilder` & `OrderTimelineWidget`):** Chuẩn hóa chuỗi sự kiện `placed → confirmed → shipper_accepted → picked_up → shipping → delivered / cancelled / delivery_failed` xuyên suốt giữa **Người mua**, **Tiểu thương** và **Shipper**, tự động tổng hợp các mốc tối thiểu cho đơn hàng cũ chưa có mảng `timeline`.
- **Module Shipper (`lib/feature/shipper/`):** Triển khai Clean Architecture đầy đủ (Domain/Data/Presentation) cho phép lọc đơn theo chợ, nhận đơn, tick lấy hàng từng sạp, mở chỉ đường Google Maps, xác nhận thu COD, báo sự cố và đối soát COD (`cod_settlements`).
- **Module Thu thuế & Sổ chợ (`lib/feature/admin/tax_ledger/`):** Theo dõi trạng thái thu thuế gian hàng theo tháng (`tax_receipts`), tự động hạch toán vào sổ chợ (`market_ledger`), thêm bút toán thu/chi và xuất báo cáo CSV chuẩn RFC-4180 kèm UTF-8 BOM (`csv_exporter_io.dart` / `csv_exporter_stub.dart`).
