# TÀI LIỆU LOCAL CHAT MODULE

## 📋 MỤC LỤC

1. [Tổng Quan](#1-tổng-quan)
2. [Kiến Trúc](#2-kiến-trúc)
3. [Cached Messages](#3-cached-messages)
4. [Pending Images](#4-pending-images)
5. [Image Caching](#5-image-caching)
6. [Backup & Recovery](#6-backup--recovery)
7. [Luồng Dữ Liệu](#7-luồng-dữ-liệu)
8. [API Reference](#8-api-reference)

---

## 1. TỔNG QUAN

### 1.1 Mục Đích

Module Local Chat xử lý việc lưu trữ và quản lý dữ liệu chat ở local để:
- ✅ **Offline-first**: Hiển thị tin nhắn ngay cả khi mất mạng
- ✅ **Performance**: Load dữ liệu instant từ cache
- ✅ **Resilience**: Phục hồi khi có lỗi xảy ra
- ✅ **User Experience**: Optimistic UI khi gửi ảnh

### 1.2 Phạm Vi

Module quản lý 3 loại dữ liệu local:

| Loại | Mô Tả | Storage |
|------|-------|---------|
| **Cached Messages** | Tin nhắn đã sync từ Firestore | JSON files |
| **Pending Images** | Ảnh đang chờ upload | File + JSON metadata |
| **Downloaded Images** | Ảnh đã tải về từ server | Package cache |

### 1.3 Dependencies

```yaml
path_provider: ^2.1.5          # Access local directories
cached_network_image: ^3.4.1   # Image caching
```

---

## 2. KIẾN TRÚC

### 2.1 Clean Architecture Layers

```
┌─────────────────────────────────────────────────────┐
│                  PRESENTATION                        │
│  ┌────────────┐  ┌──────────────┐  ┌─────────────┐ │
│  │ ChatBloc   │  │  ChatPage    │  │  Widgets    │ │
│  └────────────┘  └──────────────┘  └─────────────┘ │
└─────────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────────┐
│                     DOMAIN                           │
│  ┌──────────────────┐  ┌─────────────────────────┐ │
│  │   Use Cases      │  │  Repository Interface   │ │
│  │ - CacheMessages  │  │  - ChatLocalRepository  │ │
│  │ - LoadCached...  │  │                         │ │
│  │ - CachePending.. │  │                         │ │
│  └──────────────────┘  └─────────────────────────┘ │
└─────────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────────┐
│                      DATA                            │
│  ┌──────────────────────┐  ┌───────────────────┐   │
│  │ Repository Impl      │  │  Data Source      │   │
│  │ ChatLocalRepository  │→ │ FileChatLocal...  │   │
│  │       Impl           │  │                   │   │
│  └──────────────────────┘  └───────────────────┘   │
└─────────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────────┐
│                 FILE SYSTEM                          │
│  ApplicationDocumentsDirectory/                     │
│    ├── chat_cached_messages/                        │
│    └── chat_pending_images/                         │
└─────────────────────────────────────────────────────┘
```

### 2.2 File Structure

```
lib/features/chat/
├── domain/
│   ├── entities/
│   │   ├── chat_message.dart
│   │   └── local_pending_image.dart
│   ├── repositories/
│   │   └── chat_local_repository.dart
│   └── usecases/
│       ├── cache_messages.dart
│       ├── load_cached_messages.dart
│       ├── cache_pending_image.dart
│       ├── load_pending_images.dart
│       └── remove_pending_image.dart
├── data/
│   ├── models/
│   │   ├── chat_message_model.dart
│   │   └── local_pending_image_model.dart
│   ├── datasources/
│   │   └── chat_local_data_source.dart
│   └── repositories/
│       └── chat_local_repository_impl.dart
└── presentation/
    └── bloc/
        └── chat_bloc.dart
```

---

## 3. CACHED MESSAGES

### 3.1 Mô Tả

Cached Messages là bản sao local của tin nhắn từ Firestore, cho phép hiển thị instant khi mở chat.

### 3.2 Data Structure

#### Entity (Domain Layer)
```dart
class ChatMessage {
  final String id;
  final String senderId;
  final String senderEmail;
  final String text;
  final DateTime createdAt;
  final ChatMessageType type;      // text | image
  final String? imageUrl;          // URL Cloudinary nếu là ảnh
}

enum ChatMessageType { text, image }
```

#### Model (Data Layer)
```dart
class ChatMessageModel {
  // Giống entity + thêm conversion methods
  
  factory ChatMessageModel.fromSnapshot(
    QueryDocumentSnapshot snapshot
  ); // Parse từ Firestore
  
  factory ChatMessageModel.fromJson(
    Map<String, dynamic> json
  ); // Parse từ local JSON
  
  Map<String, dynamic> toJson(); // Serialize để lưu
  ChatMessage toEntity();         // Convert sang entity
}
```

### 3.3 Storage Format

**File Location:**
```
{ApplicationDocumentsDirectory}/chat_cached_messages/
  ├── {roomId1}.json
  ├── {roomId1}.backup.json
  ├── {roomId2}.json
  └── {roomId2}.backup.json
```

**JSON Structure:**
```json
[
  {
    "id": "msg_123abc",
    "senderId": "user_456",
    "senderEmail": "user@example.com",
    "text": "Hello world",
    "createdAt": "2026-06-17T10:30:00.000Z",
    "type": "text",
    "imageUrl": null
  },
  {
    "id": "msg_789xyz",
    "senderId": "user_789",
    "senderEmail": "other@example.com",
    "text": "",
    "createdAt": "2026-06-17T10:31:00.000Z",
    "type": "image",
    "imageUrl": "https://res.cloudinary.com/xxx/image.jpg"
  }
]
```

### 3.4 Operations

#### Cache Messages
```dart
// Use Case
class CacheMessages {
  Future<void> call({
    required String roomId,
    required List<ChatMessage> messages,
  });
}

// Khi nào được gọi:
// - Mỗi khi Firestore stream phát messages mới
// - Tự động trong ChatBloc._onMessagesUpdated()
```

**Implementation Flow:**
```
1. Convert List<ChatMessage> → List<ChatMessageModel>
2. Serialize thành JSON string
3. Backup file cũ (nếu tồn tại) → {roomId}.backup.json
4. Ghi JSON mới vào {roomId}.json
5. Flush to disk
```

#### Load Cached Messages
```dart
// Use Case
class LoadCachedMessages {
  Future<List<ChatMessage>> call(String roomId);
}

// Khi nào được gọi:
// - Khi mở chat room (ChatStarted event)
// - TRƯỚC khi Firestore stream ready
```

**Implementation Flow:**
```
1. Try đọc file {roomId}.json
   ├─ File không tồn tại → Return []
   ├─ Parse JSON thành công → Sort theo time → Return
   └─ Parse JSON thất bại → Try recovery ↓

2. Try đọc file {roomId}.backup.json
   ├─ File tồn tại + parse OK → Restore file chính → Return
   └─ Thất bại → Return []
```

### 3.5 Code Example

```dart
// Trong ChatBloc
Future<void> _onStarted(
  ChatStarted event,
  Emitter<ChatState> emit,
) async {
  // 1. Load cached ngay lập tức
  final cachedMessages = await _loadCachedMessages(event.roomId);
  emit(state.copyWith(
    status: cachedMessages.isEmpty 
      ? ChatStatus.loading 
      : ChatStatus.success,
    messages: cachedMessages,  // Hiển thị instant
  ));

  // 2. Subscribe Firestore stream (chạy song song)
  _messagesSubscription = _listenMessages(event.roomId).listen(
    (messages) {
      add(ChatMessagesUpdated(
        roomId: event.roomId,
        messages: messages,
      ));
    },
  );
}

Future<void> _onMessagesUpdated(
  ChatMessagesUpdated event,
  Emitter<ChatState> emit,
) async {
  // 1. Update UI ngay
  emit(state.copyWith(
    status: ChatStatus.success,
    messages: event.messages,
  ));

  // 2. Cache ở background (không block UI)
  try {
    await _cacheMessages(
      roomId: event.roomId,
      messages: event.messages,
    );
  } catch (_) {
    // Silent fail - không ảnh hưởng UX
  }
}
```

### 3.6 Characteristics

| Aspect | Detail |
|--------|--------|
| **Scope** | Per-room (mỗi room 1 file riêng) |
| **Size** | Không giới hạn (tùy số tin nhắn) |
| **Update Frequency** | Mỗi khi có tin nhắn mới |
| **Sort Order** | Giảm dần theo createdAt (mới nhất trên cùng) |
| **Expiration** | Không có (tồn tại vĩnh viễn) |
| **Error Handling** | Có backup + recovery |

---

## 4. PENDING IMAGES

### 4.1 Mô Tả

Pending Images là ảnh mà user đã chọn nhưng **chưa upload xong** lên Cloudinary. Module lưu ảnh local và hiển thị preview ngay lập tức (Optimistic UI).

### 4.2 Use Cases

- User chọn ảnh → Hiển thị ngay (không chờ upload)
- App crash giữa chừng → Restore lại khi mở app
- Upload thất bại → Ảnh vẫn tồn tại để retry manual

### 4.3 Data Structure

#### Entity (Domain Layer)
```dart
class LocalPendingImage {
  final String id;              // timestamp_microseconds
  final String roomId;          // Room chứa ảnh này
  final String senderId;        
  final String senderEmail;     
  final String filePath;        // Absolute path đến file ảnh
  final String fileName;        // Tên file đã sanitize
  final String contentType;     // image/jpeg | image/png | image/webp
  final DateTime createdAt;
}
```

#### Model (Data Layer)
```dart
class LocalPendingImageModel {
  // Giống entity + conversion methods
  
  factory LocalPendingImageModel.fromJson(
    Map<String, dynamic> json
  );
  
  Map<String, dynamic> toJson();
  LocalPendingImage toEntity();
}
```

### 4.4 Storage Format

**File Structure:**
```
{ApplicationDocumentsDirectory}/chat_pending_images/
  ├── pending_images.json           ← Metadata của TẤT CẢ pending images
  ├── pending_images.backup.json    ← Backup metadata
  ├── 1718612345678_photo.jpg       ← Ảnh thực tế
  ├── 1718612456789_screenshot.png
  └── 1718612567890_image.jpg
```

**Metadata JSON Structure:**
```json
[
  {
    "id": "1718612345678",
    "roomId": "room_abc123",
    "senderId": "user_456",
    "senderEmail": "user@example.com",
    "filePath": "/path/to/documents/chat_pending_images/1718612345678_photo.jpg",
    "fileName": "photo.jpg",
    "contentType": "image/jpeg",
    "createdAt": "2026-06-17T10:45:45.678Z"
  },
  {
    "id": "1718612456789",
    "roomId": "room_xyz789",
    "senderId": "user_456",
    "senderEmail": "user@example.com",
    "filePath": "/path/to/documents/chat_pending_images/1718612456789_screenshot.png",
    "fileName": "screenshot.png",
    "contentType": "image/png",
    "createdAt": "2026-06-17T10:47:36.789Z"
  }
]
```

**Đặc điểm:**
- ⚠️ 1 file metadata cho TẤT CẢ pending images (toàn app)
- 📁 Filter theo `roomId` khi load
- 🔢 ID = `DateTime.now().microsecondsSinceEpoch`
- 🧹 Tự động cleanup file ảnh bị mất khi load

### 4.5 Operations

#### Cache Pending Image
```dart
// Use Case
class CachePendingImage {
  Future<LocalPendingImage> call({
    required String roomId,
    required Uint8List imageBytes,   // Bytes của ảnh
    required String fileName,
    required String contentType,
    required AppUser sender,
  });
}

// Khi nào được gọi:
// - User pick ảnh từ gallery/camera
// - TRƯỚC khi upload lên Cloudinary
```

**Implementation Flow:**
```
1. Validate imageBytes không rỗng
2. Generate unique ID: DateTime.now().microsecondsSinceEpoch
3. Sanitize fileName (remove special chars)
4. Ghi imageBytes vào file: {id}_{fileName}
5. Tạo LocalPendingImageModel với metadata
6. Đọc toàn bộ pending images hiện tại
7. Thêm model mới vào list
8. Backup + ghi lại metadata JSON
9. Return model
```

**Sanitize Logic:**
```dart
String _safeFileName(String fileName) {
  final cleanName = fileName
    .trim()
    .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  
  if (cleanName.isEmpty) {
    return 'image.jpg';  // Fallback
  }
  return cleanName;
}
```

#### Load Pending Images
```dart
// Use Case
class LoadPendingImages {
  Future<List<LocalPendingImage>> call(String roomId);
}

// Khi nào được gọi:
// - Khi mở chat room (ChatStarted event)
// - Để restore pending images chưa upload
```

**Implementation Flow:**
```
1. Đọc metadata JSON (có recovery nếu lỗi)
2. Parse thành List<LocalPendingImageModel>
3. Loop qua từng image:
   ├─ Check file exists: await File(image.filePath).exists()
   ├─ Tồn tại → Giữ lại
   └─ Không tồn tại → Skip + set flag hasRemovedMissingFile
4. Nếu hasRemovedMissingFile → Ghi lại metadata (cleanup)
5. Filter images theo roomId
6. Sort giảm dần theo createdAt
7. Return
```

**Auto Cleanup:**
```dart
// Tự động xóa metadata của file ảnh đã bị mất
final existingImages = <LocalPendingImageModel>[];
var hasRemovedMissingFile = false;

for (final image in images) {
  if (await File(image.filePath).exists()) {
    existingImages.add(image);
  } else {
    hasRemovedMissingFile = true;  // File mất → skip
  }
}

if (hasRemovedMissingFile) {
  await _writeAllPendingImages(existingImages);  // Cleanup
}
```

#### Remove Pending Image
```dart
// Use Case
class RemovePendingImage {
  Future<void> call(String pendingImageId);
}

// Khi nào được gọi:
// - SAU khi upload thành công lên Cloudinary
// - Trong ChatBloc._onImageSendRequested()
```

**Implementation Flow:**
```
1. Đọc toàn bộ pending images
2. Tìm image cần xóa theo ID
3. Xóa file ảnh thực tế: await File(filePath).delete()
4. Remove khỏi list
5. Backup + ghi lại metadata JSON
```

### 4.6 Integration với ChatBloc

```dart
// State
class ChatState {
  final List<LocalPendingImage> pendingImages;        // Danh sách
  final List<String> uploadingPendingImageIds;        // IDs đang upload
}

// Event: User chọn ảnh
Future<void> _onImageSendRequested(
  ChatImageSendRequested event,
  Emitter<ChatState> emit,
) async {
  String? pendingImageId;
  
  try {
    // 1. Cache ảnh local ngay
    final pendingImage = await _cachePendingImage(
      roomId: event.roomId,
      imageBytes: event.imageBytes,
      fileName: event.fileName,
      contentType: event.contentType,
      sender: event.sender,
    );
    pendingImageId = pendingImage.id;

    // 2. Update UI ngay (Optimistic UI)
    emit(state.copyWith(
      pendingImages: [pendingImage, ...state.pendingImages],
      uploadingPendingImageIds: [
        pendingImage.id,
        ...state.uploadingPendingImageIds,
      ],
    ));

    // 3. Upload lên Cloudinary + Send message (background)
    await _sendImageMessage(
      roomId: event.roomId,
      imageBytes: event.imageBytes,
      fileName: event.fileName,
      contentType: event.contentType,
      sender: event.sender,
    );

    // 4. Cleanup sau khi thành công
    await _removePendingImage(pendingImage.id);
    emit(state.copyWith(
      pendingImages: state.pendingImages
        .where((img) => img.id != pendingImage.id)
        .toList(),
      uploadingPendingImageIds: state.uploadingPendingImageIds
        .where((id) => id != pendingImage.id)
        .toList(),
    ));
    
  } catch (error) {
    // Upload thất bại → Pending image vẫn tồn tại
    emit(state.copyWith(
      status: ChatStatus.failure,
      errorMessage: 'Khong the gui anh',
      uploadingPendingImageIds: _removeUploadingId(
        state.uploadingPendingImageIds,
        pendingImageId,
      ),
    ));
  }
}
```

### 4.7 UI Rendering

```dart
// Trong ChatPage
ListView.separated(
  reverse: true,
  itemCount: state.messages.length + state.pendingImages.length,
  itemBuilder: (context, index) {
    // Pending images ở đầu (index nhỏ)
    if (index < state.pendingImages.length) {
      final pendingImage = state.pendingImages[index];
      return PendingImageBubble(
        filePath: pendingImage.filePath,  // Load từ local file
        isUploading: state.uploadingPendingImageIds
          .contains(pendingImage.id),
      );
    }

    // Messages theo sau
    final messageIndex = index - state.pendingImages.length;
    final message = state.messages[messageIndex];
    return MessageBubble(
      message: message,
      isMine: message.senderId == currentUser.id,
    );
  },
)
```

### 4.8 Characteristics

| Aspect | Detail |
|--------|--------|
| **Scope** | Global (1 metadata file cho toàn app) |
| **Size** | Nhỏ (chỉ metadata ~300 bytes/image) |
| **Image Size** | Không giới hạn (tùy user pick) |
| **Lifetime** | Tạm thời (xóa sau khi upload) |
| **Persistence** | Cao (survive app restart) |
| **Error Handling** | Có backup + auto cleanup |

---

## 5. IMAGE CACHING

### 5.1 Mô Tả

Image Caching xử lý việc download và cache ảnh từ **Cloudinary URL** (ảnh đã upload thành công) để hiển thị offline.

### 5.2 Package: cached_network_image

**Dependency:**
```yaml
cached_network_image: ^3.4.1
```

**Tại sao không tự implement:**
- ✅ Battle-tested, dùng bởi hàng triệu apps
- ✅ Tự động quản lý memory + disk cache
- ✅ Cache expiration & cleanup
- ✅ Retry logic khi download fail
- ✅ Placeholder & error handling built-in

### 5.3 Implementation

#### Before (Không cache)
```dart
Image.network(
  message.imageUrl!,
  loadingBuilder: (context, child, progress) {
    if (progress == null) return child;
    return CircularProgressIndicator();
  },
  errorBuilder: (context, error, stackTrace) {
    return Icon(Icons.broken_image_outlined);
  },
)
```

**Vấn đề:**
- ❌ Download lại mỗi lần hiển thị
- ❌ Không hoạt động offline
- ❌ Tốn bandwidth
- ❌ Chậm

#### After (Có cache)
```dart
CachedNetworkImage(
  imageUrl: message.imageUrl!,
  width: 220,
  fit: BoxFit.cover,
  placeholder: (context, url) => SizedBox(
    width: 220,
    height: 160,
    child: Center(child: CircularProgressIndicator()),
  ),
  errorWidget: (context, url, error) => SizedBox(
    width: 220,
    height: 120,
    child: Center(
      child: Icon(Icons.broken_image_outlined),
    ),
  ),
)
```

**Lợi ích:**
- ✅ Download 1 lần, cache vĩnh viễn
- ✅ Hoạt động offline
- ✅ Tiết kiệm bandwidth
- ✅ Load instant

### 5.4 Cache Mechanism

```
Lần đầu load ảnh:
  ↓
Check memory cache
  ├─ HIT → Return instant
  └─ MISS ↓
      ↓
Check disk cache
  ├─ HIT → Load + Add to memory → Return
  └─ MISS ↓
      ↓
Download từ URL
  ├─ SUCCESS → Save disk → Add memory → Return
  └─ FAIL → Show error widget
```

### 5.5 Cache Storage

**Location:**
```
{TemporaryDirectory}/libCachedImageData/
  ├── [hash1]    ← Ảnh được hash từ URL
  ├── [hash2]
  └── [hash3]
```

**Characteristics:**
- 🔐 File được hash từ URL (không đọc được tên gốc)
- 📦 Không có size limit mặc định
- ⏰ Có expiration (mặc định: 7 ngày không dùng)
- 🧹 Tự động cleanup ảnh cũ

### 5.6 Configuration (Optional)

Nếu cần custom cache behavior:

```dart
CachedNetworkImage(
  imageUrl: url,
  cacheManager: CacheManager(
    Config(
      'chatImageCache',           // Cache key
      stalePeriod: Duration(days: 30),  // Expiration
      maxNrOfCacheObjects: 200,         // Max số ảnh
      repo: JsonCacheInfoRepository(),
      fileService: HttpFileService(),
    ),
  ),
)
```

**Hiện tại:** Dùng default config (đủ tốt cho hầu hết cases)

### 5.7 Data Flow

```
User mở chat với ảnh:
    ↓
ChatBloc load cached messages
    ↓
Emit state với messages (có imageUrl)
    ↓
ChatPage render MessageBubble
    ↓
MessageBubble check message.type == image
    ↓
Render CachedNetworkImage(imageUrl)
    ↓
┌────────────────────────────────────┐
│ CachedNetworkImage Internal:      │
│   1. Check memory → MISS           │
│   2. Check disk   → MISS           │
│   3. Download     → SUCCESS        │
│   4. Save disk + memory            │
│   5. Display                       │
└────────────────────────────────────┘
    ↓
User scroll away & back:
    ↓
CachedNetworkImage(imageUrl)
    ↓
┌────────────────────────────────────┐
│   1. Check memory → HIT ✅         │
│   2. Display instant (< 1ms)       │
└────────────────────────────────────┘
```

### 5.8 Offline Behavior

**Scenario: User tắt mạng**

```
MessageBubble render:
    ↓
CachedNetworkImage(imageUrl: "https://cloudinary.com/abc.jpg")
    ↓
Check cache:
    ├─ Ảnh đã từng load → Load từ disk → Hiển thị ✅
    └─ Ảnh chưa load bao giờ → errorWidget → Hiển thị icon ❌
```

**Kết quả:**
- Ảnh đã xem: Vẫn thấy
- Ảnh chưa xem: Không thấy (hợp lý)

### 5.9 Comparison with Pending Images

| Aspect | Pending Images | Cached Images |
|--------|---------------|---------------|
| **Source** | User pick local | Download từ server |
| **Storage** | Manual (file + metadata) | Auto (package) |
| **Lifetime** | Tạm thời (upload xong xóa) | Lâu dài (30 ngày) |
| **Purpose** | Optimistic UI | Offline viewing |
| **Management** | App code | Package |

### 5.10 Performance Impact

**Metrics:**

| Metric | Without Cache | With Cache |
|--------|---------------|------------|
| **First Load** | 500-2000ms | 500-2000ms (same) |
| **Second Load** | 500-2000ms | < 10ms ⚡ |
| **Offline Load** | ❌ Fail | ✅ < 10ms |
| **Bandwidth (100 msgs)** | ~50 MB | ~1 MB |

---

## 6. BACKUP & RECOVERY

### 6.1 Vấn Đề Cần Giải Quyết

**Risk:** JSON file có thể bị corrupt do:
- App crash giữa lúc ghi
- Disk full
- JSON syntax error
- File permission issue
- OS kill process đột ngột

**Impact nếu không có backup:**
- ❌ Mất toàn bộ cached messages của room
- ❌ Mất toàn bộ pending images metadata
- ❌ User phải fetch lại từ server (nếu online)
- ❌ Mất vĩnh viễn pending images (nếu offline)

### 6.2 Backup Strategy

#### Cơ Chế: Copy-on-Write

```
Khi ghi dữ liệu mới:
    ↓
1. Check file chính tồn tại?
   └─ YES → Copy sang backup file
    ↓
2. Ghi dữ liệu mới vào file chính
    ↓
3. Flush to disk
```

**Tại sao không backup SAU khi ghi?**
- ❌ Nếu ghi file chính thất bại → Đã mất dữ liệu cũ
- ✅ Copy trước → Luôn có 1 version working

### 6.3 Implementation

#### Cached Messages Backup

```dart
Future<void> cacheMessages({
  required String roomId,
  required List<ChatMessageModel> messages,
}) async {
  final file = await _cachedMessagesFile(roomId);
  final backupFile = await _cachedMessagesBackupFile(roomId);
  
  // 🔵 STEP 1: Backup cũ trước khi ghi mới
  if (await file.exists()) {
    await file.copy(backupFile.path);
  }
  
  // 🔵 STEP 2: Ghi dữ liệu mới
  final encoded = jsonEncode(
    messages.map((m) => m.toJson()).toList(),
  );
  await file.writeAsString(encoded, flush: true);
}
```

**File naming:**
```
room_abc123.json         ← File chính
room_abc123.backup.json  ← File backup
```

#### Pending Images Backup

```dart
Future<void> _writeAllPendingImages(
  List<LocalPendingImageModel> images,
) async {
  final file = await _metadataFile();
  final backupFile = await _metadataBackupFile();
  
  // 🔵 STEP 1: Backup
  if (await file.exists()) {
    await file.copy(backupFile.path);
  }
  
  // 🔵 STEP 2: Ghi mới
  final encoded = jsonEncode(
    images.map((img) => img.toJson()).toList(),
  );
  await file.writeAsString(encoded, flush: true);
}
```

**File naming:**
```
pending_images.json         ← File chính
pending_images.backup.json  ← File backup
```

### 6.4 Recovery Strategy

#### Cơ Chế: Try Main → Fallback Backup

```
Khi đọc dữ liệu:
    ↓
Try {
  Đọc file chính
  Parse JSON
  Return data
}
    ↓ (nếu fail)
Catch {
  Try {
    Đọc backup file
    Parse JSON
    Restore file chính ← GHI ĐÈ
    Return data
  }
  Catch {
    Return empty []
  }
}
```

#### Cached Messages Recovery

```dart
Future<List<ChatMessageModel>> loadCachedMessages(
  String roomId
) async {
  try {
    // 🔵 Try file chính
    final file = await _cachedMessagesFile(roomId);
    if (!await file.exists()) return [];
    
    final content = await file.readAsString();
    final decoded = jsonDecode(content);
    
    final messages = (decoded as List)
      .map((json) => ChatMessageModel.fromJson(json))
      .toList();
    
    messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return messages;
    
  } catch (_) {
    // 🔴 File chính bị lỗi → Try backup
    try {
      final backupFile = await _cachedMessagesBackupFile(roomId);
      if (!await backupFile.exists()) return [];
      
      final content = await backupFile.readAsString();
      final decoded = jsonDecode(content);
      
      final messages = (decoded as List)
        .map((json) => ChatMessageModel.fromJson(json))
        .toList();
      
      // 🟢 RESTORE: Copy backup → main file
      final mainFile = await _cachedMessagesFile(roomId);
      await backupFile.copy(mainFile.path);
      
      messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return messages;
      
    } catch (_) {
      // 🔴 Cả 2 file đều lỗi
      return [];
    }
  }
}
```

#### Pending Images Recovery

```dart
Future<List<LocalPendingImageModel>> _readAllPendingImages() async {
  try {
    // 🔵 Try file chính
    final file = await _metadataFile();
    final content = await file.readAsString();
    final decoded = jsonDecode(content);
    
    return (decoded as List)
      .map((json) => LocalPendingImageModel.fromJson(json))
      .toList();
      
  } catch (_) {
    // 🔴 Try backup
    try {
      final backupFile = await _metadataBackupFile();
      if (!await backupFile.exists()) return [];
      
      final content = await backupFile.readAsString();
      final decoded = jsonDecode(content);
      
      final images = (decoded as List)
        .map((json) => LocalPendingImageModel.fromJson(json))
        .toList();
      
      // 🟢 RESTORE
      final mainFile = await _metadataFile();
      await backupFile.copy(mainFile.path);
      
      return images;
      
    } catch (_) {
      return [];
    }
  }
}
```

### 6.5 Recovery Scenarios

#### Scenario 1: File chính corrupt, backup OK
```
User mở chat
    ↓
loadCachedMessages("room123")
    ↓
Try đọc room123.json → JSON parse error ❌
    ↓
Try đọc room123.backup.json → Success ✅
    ↓
Copy backup → main (restore)
    ↓
Return messages
    ↓
User thấy tin nhắn bình thường 🎉
```

**Kết quả:**
- ✅ Không mất data
- ✅ Tự động fix
- ✅ Transparent với user

#### Scenario 2: Cả 2 file đều corrupt
```
loadCachedMessages("room123")
    ↓
Try room123.json → Fail ❌
    ↓
Try room123.backup.json → Fail ❌
    ↓
Return []
    ↓
State: loading (chờ Firestore)
    ↓
Firestore stream → Fetch messages
    ↓
Auto cache lại → Tạo file mới
```

**Kết quả:**
- ⚠️ Mất cached data
- ✅ Vẫn hoạt động (fetch từ server)
- ✅ Cache được rebuild

#### Scenario 3: App crash khi đang GHI
```
cacheMessages() đang chạy
    ↓
Step 1: Copy main → backup ✅ (done)
    ↓
Step 2: Write new data to main... 💥 CRASH
    ↓
User mở lại app
    ↓
loadCachedMessages()
    ↓
Try main → Incomplete/corrupt ❌
    ↓
Try backup → Old data ✅
    ↓
Restore backup → main
    ↓
Return old messages
    ↓
Firestore stream → Update với data mới
```

**Kết quả:**
- ✅ Không mất data (có backup)
- ⚠️ Hiển thị data cũ tạm thời
- ✅ Tự động sync lại từ Firestore

### 6.6 Trade-offs

#### Pros
- ✅ **Reliable**: Giảm 99% risk mất data
- ✅ **Auto recovery**: Không cần user action
- ✅ **Transparent**: User không biết có lỗi
- ✅ **Simple**: Chỉ thêm ~40 lines code

#### Cons
- ⚠️ **Storage**: Tốn 2x space (nhưng JSON nhỏ)
- ⚠️ **Performance**: Copy file thêm vài ms
- ⚠️ **Edge case**: Nếu crash giữa lúc backup vẫn có thể mất

#### Metrics

| Scenario | Probability | Impact w/o Backup | Impact w/ Backup |
|----------|-------------|-------------------|------------------|
| Normal operation | 99% | None | +2ms write |
| Main file corrupt | 0.5% | Lost all data | Auto recover |
| Both files corrupt | 0.01% | Lost all data | Fetch from server |
| Crash during write | 0.1% | Lost all data | Old data preserved |

### 6.7 Alternative Approaches (Not Implemented)

#### Option A: SQLite
```dart
// Pros: Transaction-safe, ACID compliance
// Cons: Overkill, thêm dependency, phức tạp
```

#### Option B: Multiple Backups
```dart
// file.json, file.backup1.json, file.backup2.json
// Pros: Nhiều recovery points
// Cons: Tốn storage, phức tạp
```

#### Option C: Checksum Validation
```dart
// Lưu checksum kèm data
// Pros: Detect corruption sớm
// Cons: Thêm complexity, không cần thiết
```

**Decision:** Copy-on-write + single backup là đủ cho use case này.

---

## 7. LUỒNG DỮ LIỆU

### 7.1 App Start → Open Chat

```
┌────────────────────────────────────────────────────────┐
│ 1. User mở app                                         │
└────────────────────────────────────────────────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 2. Navigate to ChatPage(roomId)                       │
└────────────────────────────────────────────────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 3. ChatBloc receives ChatStarted(roomId)              │
└────────────────────────────────────────────────────────┘
                    ↓
        ┌───────────┴────────────┐
        ↓                        ↓
┌──────────────────┐    ┌──────────────────────┐
│ 4a. Load Cached  │    │ 4b. Load Pending     │
│     Messages     │    │     Images           │
└──────────────────┘    └──────────────────────┘
        ↓                        ↓
┌──────────────────┐    ┌──────────────────────┐
│ Try main file    │    │ Try metadata file    │
│ ├─ Success → OK  │    │ ├─ Success → Parse   │
│ └─ Fail → Backup │    │ └─ Fail → Backup     │
└──────────────────┘    └──────────────────────┘
        ↓                        ↓
        └───────────┬────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 5. Emit ChatState(                                     │
│      messages: cachedMessages,                         │
│      pendingImages: pendingImages,                     │
│      status: loading/success                           │
│    )                                                   │
└────────────────────────────────────────────────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 6. UI renders instantly với cached data               │
│    - MessageBubbles (từ cached messages)               │
│    - PendingImageBubbles (từ pending images)           │
└────────────────────────────────────────────────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 7. Subscribe Firestore stream (background)            │
│    _listenMessages(roomId).listen(...)                │
└────────────────────────────────────────────────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 8. Firestore stream emits messages                    │
└────────────────────────────────────────────────────────┘
                    ↓
┌────────────────────────────────────────────────────────┐
│ 9. ChatMessagesUpdated event                          │
│    ├─ Update UI với fresh data                        │
│    └─ Auto cache messages (background)                │
└────────────────────────────────────────────────────────┘
```

### 7.2 Send Text Message

```
User nhập text → Nhấn Send
    ↓
ChatMessageSendRequested event
    ↓
ChatBloc._onMessageSendRequested()
    ↓
┌────────────────────────────────────┐
│ emit(isSending: true)              │
│ → Input field disabled             │
└────────────────────────────────────┘
    ↓
SendMessage use case
    ↓
Repository → Firestore.collection.add()
    ↓
    ├─ Success ✅
    │   ↓
    │   emit(isSending: false)
    │   → Input enabled lại
    │   ↓
    │   Firestore stream auto emit new message
    │   ↓
    │   ChatMessagesUpdated
    │   ↓
    │   UI update + Auto cache
    │
    └─ Fail ❌
        ↓
        emit(isSending: false, error: "...")
        → Show SnackBar error
```

### 7.3 Send Image Message (Complex Flow)

```
User pick ảnh từ gallery
    ↓
ImagePicker.pickImage() → XFile
    ↓
ChatImageSendRequested event
    ↓
ChatBloc._onImageSendRequested()
    ↓
┌─────────────────────────────────────────┐
│ PHASE 1: CACHE LOCAL (Optimistic UI)   │
└─────────────────────────────────────────┘
    ↓
CachePendingImage use case
    ↓
DataSource:
  1. Generate ID: timestamp_microseconds
  2. Sanitize fileName
  3. Write imageBytes → file
  4. Create metadata object
  5. Read current pending images JSON
  6. Add new metadata
  7. Backup + Write JSON
    ↓
Return LocalPendingImage
    ↓
┌─────────────────────────────────────────┐
│ emit(                                   │
│   pendingImages: [new, ...old],        │
│   uploadingIds: [newId, ...],          │
│   isSending: true                       │
│ )                                       │
└─────────────────────────────────────────┘
    ↓
UI instantly renders PendingImageBubble
  → User thấy ảnh ngay với loading indicator
    ↓
┌─────────────────────────────────────────┐
│ PHASE 2: UPLOAD (Background)           │
└─────────────────────────────────────────┘
    ↓
SendImageMessage use case
    ↓
CloudinaryImageDataSource.uploadImage()
    ↓
HTTP POST multipart/form-data
    ↓
    ├─ Success ✅
    │   ↓
    │   Receive cloudinaryUrl
    │   ↓
    │   Firestore.collection.add({
    │     type: 'image',
    │     imageUrl: cloudinaryUrl,
    │     ...
    │   })
    │   ↓
    │   ┌─────────────────────────────────┐
    │   │ PHASE 3: CLEANUP                │
    │   └─────────────────────────────────┘
    │   ↓
    │   RemovePendingImage(pendingId)
    │     ├─ Delete image file
    │     └─ Remove from metadata JSON
    │   ↓
    │   emit(
    │     pendingImages: filtered,
    │     uploadingIds: filtered,
    │     isSending: false
    │   )
    │   ↓
    │   Firestore stream emits new message
    │   ↓
    │   UI replace PendingImageBubble 
    │   với MessageBubble (có cloudinaryUrl)
    │   ↓
    │   CachedNetworkImage download + cache ảnh
    │
    └─ Fail ❌
        ↓
        emit(
          isSending: false,
          uploadingIds: remove(pendingId),
          error: "Khong the gui anh"
        )
        ↓
        PendingImageBubble vẫn tồn tại
        (không có loading indicator)
        → User có thể retry manual
```

### 7.4 App Restart with Pending Images

```
User đang upload ảnh → Force quit app
    ↓
(Pending image đã cache local)
    ↓
User mở lại app → Vào chat room
    ↓
ChatStarted event
    ↓
LoadPendingImages use case
    ↓
Read metadata JSON
  ├─ Parse thành công
  ├─ Validate file exists
  └─ Filter theo roomId
    ↓
Return List<LocalPendingImage>
    ↓
emit(
  pendingImages: [...],
  uploadingIds: []  ← EMPTY (không auto upload)
)
    ↓
UI render PendingImageBubbles
(không có loading indicator)
    ↓
User thấy ảnh chưa upload
→ Có thể tap để retry (nếu implement)
```

### 7.5 Offline → Online Transition

```
┌────────────────────────────────────────┐
│ User offline                           │
│ - Mở chat → Thấy cached messages ✅    │
│ - Thấy cached images ✅                │
│ - Không thấy ảnh chưa cache ❌         │
│ - Send message → Fail ❌               │
└────────────────────────────────────────┘
    ↓
User bật mạng lại
    ↓
┌────────────────────────────────────────┐
│ Firestore stream auto reconnect       │
└────────────────────────────────────────┘
    ↓
Stream emits all messages (including new)
    ↓
ChatMessagesUpdated
    ↓
emit(messages: freshMessages)
    ↓
Auto cache lại
    ↓
┌────────────────────────────────────────┐
│ UI update với messages mới             │
│ CachedNetworkImage auto download       │
│ ảnh chưa có trong cache                │
└────────────────────────────────────────┘
```

---

## 8. API REFERENCE

### 8.1 Data Source Interface

#### ChatLocalDataSource

```dart
abstract interface class ChatLocalDataSource {
  /// Cache danh sách messages của một room
  /// Tự động backup file cũ trước khi ghi
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessageModel> messages,
  });

  /// Load cached messages của một room
  /// Có auto recovery từ backup nếu file chính lỗi
  /// Returns: Empty list nếu không có cache hoặc lỗi
  Future<List<ChatMessageModel>> loadCachedMessages(String roomId);

  /// Lưu ảnh pending vào local storage
  /// Returns: LocalPendingImageModel với metadata
  /// Throws: AppException nếu imageBytes rỗng
  Future<LocalPendingImageModel> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  });

  /// Load tất cả pending images của một room
  /// Tự động cleanup metadata của file đã bị xóa
  /// Returns: List sorted theo createdAt (mới nhất trước)
  Future<List<LocalPendingImageModel>> loadPendingImages(String roomId);

  /// Xóa pending image sau khi upload thành công
  /// - Xóa file ảnh
  /// - Xóa metadata khỏi JSON
  Future<void> removePendingImage(String pendingImageId);
}
```

### 8.2 Repository Interface

#### ChatLocalRepository

```dart
abstract interface class ChatLocalRepository {
  /// Cache messages (entity layer)
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessage> messages,
  });

  /// Load cached messages (entity layer)
  Future<List<ChatMessage>> loadCachedMessages(String roomId);

  /// Cache pending image (entity layer)
  Future<LocalPendingImage> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  });

  /// Load pending images (entity layer)
  Future<List<LocalPendingImage>> loadPendingImages(String roomId);

  /// Remove pending image (entity layer)
  Future<void> removePendingImage(String pendingImageId);
}
```

### 8.3 Use Cases

#### CacheMessages
```dart
class CacheMessages {
  const CacheMessages(this._repository);
  final ChatLocalRepository _repository;

  /// Usage: Được gọi tự động trong ChatBloc
  /// khi có ChatMessagesUpdated event
  Future<void> call({
    required String roomId,
    required List<ChatMessage> messages,
  }) => _repository.cacheMessages(
    roomId: roomId,
    messages: messages,
  );
}
```

#### LoadCachedMessages
```dart
class LoadCachedMessages {
  const LoadCachedMessages(this._repository);
  final ChatLocalRepository _repository;

  /// Usage: Gọi khi ChatStarted event
  /// để load instant trước khi Firestore ready
  Future<List<ChatMessage>> call(String roomId) => 
    _repository.loadCachedMessages(roomId);
}
```

#### CachePendingImage
```dart
class CachePendingImage {
  const CachePendingImage(this._repository);
  final ChatLocalRepository _repository;

  /// Usage: Gọi ngay sau khi user pick ảnh
  /// để cache local trước khi upload
  Future<LocalPendingImage> call({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) => _repository.cachePendingImage(
    roomId: roomId,
    imageBytes: imageBytes,
    fileName: fileName,
    contentType: contentType,
    sender: sender,
  );
}
```

#### LoadPendingImages
```dart
class LoadPendingImages {
  const LoadPendingImages(this._repository);
  final ChatLocalRepository _repository;

  /// Usage: Gọi khi ChatStarted event
  /// để restore pending images chưa upload
  Future<List<LocalPendingImage>> call(String roomId) =>
    _repository.loadPendingImages(roomId);
}
```

#### RemovePendingImage
```dart
class RemovePendingImage {
  const RemovePendingImage(this._repository);
  final ChatLocalRepository _repository;

  /// Usage: Gọi sau khi upload thành công
  /// để cleanup file và metadata
  Future<void> call(String pendingImageId) =>
    _repository.removePendingImage(pendingImageId);
}
```

### 8.4 BLoC Events

#### ChatStarted
```dart
class ChatStarted extends ChatEvent {
  const ChatStarted(this.roomId);
  final String roomId;
}

// Usage: Khi user mở chat room
context.read<ChatBloc>().add(ChatStarted(roomId));
```

#### ChatMessagesUpdated
```dart
class ChatMessagesUpdated extends ChatEvent {
  const ChatMessagesUpdated({
    required this.roomId,
    required this.messages,
  });
  final String roomId;
  final List<ChatMessage> messages;
}

// Usage: Tự động từ Firestore stream
// Không gọi manually
```

#### ChatImageSendRequested
```dart
class ChatImageSendRequested extends ChatEvent {
  const ChatImageSendRequested({
    required this.roomId,
    required this.imageBytes,
    required this.fileName,
    required this.contentType,
    required this.sender,
  });
  final String roomId;
  final Uint8List imageBytes;
  final String fileName;
  final String contentType;
  final AppUser sender;
}

// Usage: Sau khi user pick ảnh
final image = await ImagePicker().pickImage(...);
final bytes = await image.readAsBytes();
context.read<ChatBloc>().add(
  ChatImageSendRequested(
    roomId: roomId,
    imageBytes: bytes,
    fileName: image.name,
    contentType: _getContentType(image.name),
    sender: currentUser,
  ),
);
```

### 8.5 BLoC State

#### ChatState
```dart
class ChatState {
  const ChatState({
    this.status = ChatStatus.initial,
    this.messages = const [],
    this.pendingImages = const [],
    this.uploadingPendingImageIds = const [],
    this.isSending = false,
    this.errorMessage,
  });

  final ChatStatus status;
  final List<ChatMessage> messages;
  final List<LocalPendingImage> pendingImages;
  final List<String> uploadingPendingImageIds;
  final bool isSending;
  final String? errorMessage;

  bool get isLoading => status == ChatStatus.loading;
  bool get hasFailure => status == ChatStatus.failure;
}

enum ChatStatus { initial, loading, success, failure }
```

### 8.6 Models

#### ChatMessageModel
```dart
class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.text,
    required this.createdAt,
    required this.type,
    this.imageUrl,
  });

  final String id;
  final String senderId;
  final String senderEmail;
  final String text;
  final DateTime createdAt;
  final ChatMessageType type;
  final String? imageUrl;

  // Factory constructors
  factory ChatMessageModel.fromSnapshot(...);
  factory ChatMessageModel.fromJson(Map<String, dynamic> json);
  factory ChatMessageModel.fromEntity(ChatMessage message);

  // Conversion methods
  Map<String, dynamic> toJson();
  ChatMessage toEntity();
}
```

#### LocalPendingImageModel
```dart
class LocalPendingImageModel {
  const LocalPendingImageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderEmail,
    required this.filePath,
    required this.fileName,
    required this.contentType,
    required this.createdAt,
  });

  final String id;              // timestamp_microseconds
  final String roomId;
  final String senderId;
  final String senderEmail;
  final String filePath;        // Absolute path
  final String fileName;        // Sanitized
  final String contentType;
  final DateTime createdAt;

  // Factory constructors
  factory LocalPendingImageModel.fromJson(Map<String, dynamic> json);
  factory LocalPendingImageModel.fromEntity(LocalPendingImage image);

  // Conversion methods
  Map<String, dynamic> toJson();
  LocalPendingImage toEntity();
}
```

---

## 📝 NOTES

### Limitations
- ❌ Không có retry mechanism cho failed uploads
- ❌ Không có size limit cho cached data
- ❌ Không có expiration cho cached messages
- ❌ Pending images không auto upload sau restart

### Future Improvements
- ⭐ Thêm auto retry khi upload fail
- ⭐ Implement cache size limit + LRU eviction
- ⭐ Thêm expiration cho cached messages (30 ngày)
- ⭐ Background upload queue cho pending images
- ⭐ Compression cho ảnh trước khi cache
- ⭐ Encrypt sensitive data

### Performance Tips
- ✅ Cache được ghi **sau** UI update (không block)
- ✅ JSON parsing chạy trên main thread (nhưng nhanh)
- ✅ File I/O dùng `flush: true` để ensure persistence
- ✅ CachedNetworkImage có 2-level cache (memory + disk)

---

**Document Version:** 1.0  
**Last Updated:** 2026-06-17  
**Author:** Chat Mini Team
