import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../../../../core/error/app_exception.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../models/chat_message_model.dart';
import '../models/local_pending_image_model.dart';

abstract interface class ChatLocalDataSource {
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessageModel> messages,
  });

  Future<List<ChatMessageModel>> loadCachedMessages(String roomId);

  Future<LocalPendingImageModel> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  });

  Future<List<LocalPendingImageModel>> loadPendingImages(String roomId);

  Future<void> removePendingImage(String pendingImageId);
}

class FileChatLocalDataSource implements ChatLocalDataSource {
  const FileChatLocalDataSource();

  static const _folderName = 'chat_pending_images';
  static const _messagesFolderName = 'chat_cached_messages';
  static const _metadataFileName = 'pending_images.json';
  static const _metadataBackupFileName = 'pending_images.backup.json';

  @override
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessageModel> messages,
  }) async {
    final file = await _cachedMessagesFile(roomId);
    final backupFile = await _cachedMessagesBackupFile(roomId);
    
    // Backup cũ trước khi ghi mới
    if (await file.exists()) {
      await file.copy(backupFile.path);
    }
    
    final encoded = jsonEncode(
      messages.map((message) => message.toJson()).toList(),
    );
    await file.writeAsString(encoded, flush: true);
  }

  @override
  Future<List<ChatMessageModel>> loadCachedMessages(String roomId) async {
    try {
      final file = await _cachedMessagesFile(roomId);
      if (!await file.exists()) {
        return [];
      }

      final rawContent = await file.readAsString();
      final decoded = jsonDecode(rawContent);
      if (decoded is! List) {
        return [];
      }

      final messages = decoded
          .whereType<Map<String, dynamic>>()
          .map(ChatMessageModel.fromJson)
          .toList();
      messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return messages;
    } catch (_) {
      // Thử recover từ backup
      try {
        final backupFile = await _cachedMessagesBackupFile(roomId);
        if (await backupFile.exists()) {
          final rawContent = await backupFile.readAsString();
          final decoded = jsonDecode(rawContent);
          if (decoded is List) {
            final messages = decoded
                .whereType<Map<String, dynamic>>()
                .map(ChatMessageModel.fromJson)
                .toList();
            
            // Restore file chính từ backup
            final mainFile = await _cachedMessagesFile(roomId);
            await backupFile.copy(mainFile.path);
            
            messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return messages;
          }
        }
      } catch (_) {}
      
      return [];
    }
  }

  @override
  Future<LocalPendingImageModel> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) async {
    if (imageBytes.isEmpty) {
      throw const AppException('Khong doc duoc anh da chon.');
    }

    final directory = await _pendingDirectory();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final safeFileName = _safeFileName(fileName);
    final imageFile = File('${directory.path}/${id}_$safeFileName');
    await imageFile.writeAsBytes(imageBytes, flush: true);

    final model = LocalPendingImageModel(
      id: id,
      roomId: roomId,
      senderId: sender.id,
      senderEmail: sender.email,
      filePath: imageFile.path,
      fileName: safeFileName,
      contentType: contentType,
      createdAt: DateTime.now(),
    );

    final images = await _readAllPendingImages();
    images.add(model);
    await _writeAllPendingImages(images);

    return model;
  }

  @override
  Future<List<LocalPendingImageModel>> loadPendingImages(String roomId) async {
    final images = await _readAllPendingImages();
    final existingImages = <LocalPendingImageModel>[];
    var hasRemovedMissingFile = false;

    for (final image in images) {
      final exists = await File(image.filePath).exists();
      if (!exists) {
        hasRemovedMissingFile = true;
        continue;
      }
      existingImages.add(image);
    }

    if (hasRemovedMissingFile) {
      await _writeAllPendingImages(existingImages);
    }

    final roomImages =
        existingImages.where((image) => image.roomId == roomId).toList();
    roomImages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return roomImages;
  }

  @override
  Future<void> removePendingImage(String pendingImageId) async {
    final images = await _readAllPendingImages();
    LocalPendingImageModel? removedImage;
    final remainingImages = <LocalPendingImageModel>[];

    for (final image in images) {
      if (image.id == pendingImageId) {
        removedImage = image;
      } else {
        remainingImages.add(image);
      }
    }

    if (removedImage != null) {
      final file = File(removedImage.filePath);
      if (await file.exists()) {
        await file.delete();
      }
      await _writeAllPendingImages(remainingImages);
    }
  }

  Future<Directory> _pendingDirectory() async {
    final appDirectory = await getApplicationDocumentsDirectory();
    final pendingDirectory = Directory('${appDirectory.path}/$_folderName');
    if (!await pendingDirectory.exists()) {
      await pendingDirectory.create(recursive: true);
    }
    return pendingDirectory;
  }

  Future<Directory> _cachedMessagesDirectory() async {
    final appDirectory = await getApplicationDocumentsDirectory();
    final messagesDirectory =
        Directory('${appDirectory.path}/$_messagesFolderName');
    if (!await messagesDirectory.exists()) {
      await messagesDirectory.create(recursive: true);
    }
    return messagesDirectory;
  }

  Future<File> _cachedMessagesFile(String roomId) async {
    final directory = await _cachedMessagesDirectory();
    final safeRoomId = _safeFileName(roomId);
    return File('${directory.path}/$safeRoomId.json');
  }

  Future<File> _cachedMessagesBackupFile(String roomId) async {
    final directory = await _cachedMessagesDirectory();
    final safeRoomId = _safeFileName(roomId);
    return File('${directory.path}/$safeRoomId.backup.json');
  }

  Future<File> _metadataFile() async {
    final directory = await _pendingDirectory();
    final file = File('${directory.path}/$_metadataFileName');
    if (!await file.exists()) {
      await file.writeAsString('[]', flush: true);
    }
    return file;
  }

  Future<File> _metadataBackupFile() async {
    final directory = await _pendingDirectory();
    return File('${directory.path}/$_metadataBackupFileName');
  }

  Future<List<LocalPendingImageModel>> _readAllPendingImages() async {
    try {
      final file = await _metadataFile();
      final rawContent = await file.readAsString();
      final decoded = jsonDecode(rawContent);
      if (decoded is! List) {
        return [];
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LocalPendingImageModel.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeAllPendingImages(
    List<LocalPendingImageModel> images,
  ) async {
    final file = await _metadataFile();
    final backupFile = await _metadataBackupFile();
    
    // Backup cũ trước khi ghi mới
    if (await file.exists()) {
      await file.copy(backupFile.path);
    }
    
    final encoded = jsonEncode(images.map((image) => image.toJson()).toList());
    await file.writeAsString(encoded, flush: true);
  }

  String _safeFileName(String fileName) {
    final cleanName =
        fileName.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (cleanName.isEmpty) {
      return 'image.jpg';
    }
    return cleanName;
  }
}
