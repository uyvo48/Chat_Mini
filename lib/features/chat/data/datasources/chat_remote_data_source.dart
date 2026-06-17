import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/error/app_exception.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../models/chat_message_model.dart';
import '../models/chat_room_model.dart';
import 'cloudinary_image_data_source.dart';

abstract interface class ChatRemoteDataSource {
  Stream<List<ChatRoomModel>> listenRooms();

  Stream<List<ChatMessageModel>> listenMessages(String roomId);

  Future<void> createRoom({
    required String name,
    required AppUser creator,
  });

  Future<void> sendMessage({
    required String roomId,
    required String text,
    required AppUser sender,
  });

  Future<void> sendImageMessage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  });
}

class FirestoreChatRemoteDataSource implements ChatRemoteDataSource {
  FirestoreChatRemoteDataSource(
    this._firestore,
    this._imageUploadDataSource,
  );

  final FirebaseFirestore _firestore;
  final ImageUploadDataSource _imageUploadDataSource;

  CollectionReference<Map<String, dynamic>> get _roomsCollection {
    return _firestore.collection('chat_rooms');
  }

  CollectionReference<Map<String, dynamic>> _messagesCollection(String roomId) {
    return _roomsCollection.doc(roomId).collection('messages');
  }

  @override
  Stream<List<ChatRoomModel>> listenRooms() {
    return _roomsCollection
        .orderBy('updatedAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(ChatRoomModel.fromSnapshot).toList();
    });
  }

  @override
  Stream<List<ChatMessageModel>> listenMessages(String roomId) {
    return _messagesCollection(roomId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(ChatMessageModel.fromSnapshot).toList();
    });
  }

  @override
  Future<void> createRoom({
    required String name,
    required AppUser creator,
  }) async {
    final cleanName = _normalizeText(name);
    if (cleanName == null) {
      throw const AppException('Nhap ten phong chat');
    }

    try {
      await _roomsCollection.add({
        'name': cleanName,
        'createdBy': creator.id,
        'createdByEmail': creator.email,
        'lastMessage': null,
        'lastSenderEmail': null,
        'lastMessageType': null,
        'messageCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw AppException(_firestoreErrorMessage(error));
    } catch (_) {
      throw const AppException('Da co loi xay ra. Vui long thu lai.');
    }
  }

  @override
  Future<void> sendMessage({
    required String roomId,
    required String text,
    required AppUser sender,
  }) async {
    final cleanText = _normalizeText(text);
    if (cleanText == null) {
      throw const AppException('Nhap noi dung tin nhan');
    }

    try {
      final roomRef = _roomsCollection.doc(roomId);
      final messageRef = _messagesCollection(roomId).doc();

      await _firestore.runTransaction((transaction) async {
        transaction.set(messageRef, {
          'senderId': sender.id,
          'senderEmail': sender.email,
          'text': cleanText,
          'type': 'text',
          'imageUrl': null,
          'imagePath': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(roomRef, {
          'lastMessage': cleanText,
          'lastSenderEmail': sender.email,
          'lastMessageType': 'text',
          'messageCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (error) {
      throw AppException(_firestoreErrorMessage(error));
    } catch (_) {
      throw const AppException('Da co loi xay ra. Vui long thu lai.');
    }
  }

  @override
  Future<void> sendImageMessage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) async {
    if (imageBytes.isEmpty) {
      throw const AppException('Khong doc duoc anh da chon.');
    }

    try {
      final uploadResult = await _imageUploadDataSource.uploadChatImage(
        roomId: roomId,
        imageBytes: imageBytes,
        fileName: fileName,
        contentType: contentType,
      );
      final roomRef = _roomsCollection.doc(roomId);
      final messageRef = _messagesCollection(roomId).doc();

      await _firestore.runTransaction((transaction) async {
        transaction.set(messageRef, {
          'senderId': sender.id,
          'senderEmail': sender.email,
          'text': '',
          'type': 'image',
          'imageUrl': uploadResult.secureUrl,
          'imagePath': uploadResult.publicId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(roomRef, {
          'lastMessage': '[Anh]',
          'lastSenderEmail': sender.email,
          'lastMessageType': 'image',
          'messageCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException('Da co loi xay ra. Vui long thu lai.');
    }
  }

  String? _normalizeText(String text) {
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return null;
    }
    return cleanText;
  }

  String _firestoreErrorMessage(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Firestore Rules dang chan thao tac nay. Hay cho phep user da dang nhap doc/ghi chat_rooms.';
      case 'failed-precondition':
        return 'Firestore can them index hoac cau hinh chua san sang.';
      case 'unavailable':
        return 'Khong ket noi duoc Firestore. Vui long thu lai.';
      case 'not-found':
        return 'Khong tim thay du lieu Firestore can thiet.';
      default:
        return error.message ?? 'Khong the thuc hien thao tac chat.';
    }
  }
}
