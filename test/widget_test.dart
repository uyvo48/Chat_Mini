import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:chat_mini/features/auth/domain/entities/app_user.dart';
import 'package:chat_mini/features/auth/domain/repositories/auth_repository.dart';
import 'package:chat_mini/features/chat/domain/entities/chat_message.dart';
import 'package:chat_mini/features/chat/domain/entities/chat_room.dart';
import 'package:chat_mini/features/chat/domain/entities/local_pending_image.dart';
import 'package:chat_mini/features/chat/domain/repositories/chat_local_repository.dart';
import 'package:chat_mini/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_mini/injection_container.dart';
import 'package:chat_mini/main.dart';

void main() {
  setUp(() async {
    await AppInjection.init(
      authRepository: _FakeAuthRepository(),
      chatRepository: _FakeChatRepository(),
      chatLocalRepository: _FakeChatLocalRepository(),
    );
  });

  testWidgets('shows auth screen when user is signed out', (tester) async {
    await tester.pumpWidget(
      MyApp(authStateChanges: Stream<AppUser?>.value(null)),
    );
    await tester.pump();

    expect(find.text('Chat Mini'), findsOneWidget);
    expect(find.text('Dang nhap'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mat khau'), findsOneWidget);
  });
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.value(null);

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return AppUser(id: 'test-user', email: email);
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    return AppUser(
      id: 'test-user',
      email: email,
      displayName: displayName,
    );
  }

  @override
  Future<void> signOut() async {}
}

class _FakeChatRepository implements ChatRepository {
  @override
  Stream<List<ChatRoom>> listenRooms() {
    return Stream<List<ChatRoom>>.value(const []);
  }

  @override
  Stream<List<ChatMessage>> listenMessages(String roomId) {
    return Stream<List<ChatMessage>>.value(const []);
  }

  @override
  Future<void> createRoom({
    required String name,
    required AppUser creator,
  }) async {}

  @override
  Future<void> sendMessage({
    required String roomId,
    required String text,
    required AppUser sender,
  }) async {}

  @override
  Future<void> sendImageMessage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) async {}
}

class _FakeChatLocalRepository implements ChatLocalRepository {
  @override
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessage> messages,
  }) async {}

  @override
  Future<List<ChatMessage>> loadCachedMessages(String roomId) async {
    return const [];
  }

  @override
  Future<LocalPendingImage> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) async {
    return LocalPendingImage(
      id: 'pending-image',
      roomId: roomId,
      senderId: sender.id,
      senderEmail: sender.email,
      filePath: '/tmp/$fileName',
      fileName: fileName,
      contentType: contentType,
      createdAt: DateTime(2026),
    );
  }

  @override
  Future<List<LocalPendingImage>> loadPendingImages(String roomId) async {
    return const [];
  }

  @override
  Future<void> removePendingImage(String pendingImageId) async {}
}
