import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petme_uas/core/theme/app_theme.dart';
import 'package:petme_uas/features/chat/data/chat_repository.dart';
import 'package:petme_uas/features/chat/data/models/chat_message.dart';
import 'package:petme_uas/features/chat/data/models/chat_room.dart';
import 'package:petme_uas/features/chat/presentation/providers/chat_provider.dart';
import 'package:petme_uas/features/chat/presentation/screens/chat_room_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Backend in-memory bersama untuk mensimulasikan multi-akun (A, B, C),
/// kebijakan RLS ruang chat, dan stream pesan real-time tanpa koneksi internet.
class FakeChatBackend {
  final Map<String, ChatPetSummary> petsById = {};
  final Map<String, String> petOwnerById = {};
  final Map<String, ChatRoom> roomsById = {};
  final Map<String, List<ChatMessage>> messagesByRoom = {};
  final Map<String, StreamController<List<ChatMessage>>> _controllers = {};

  int _roomSeq = 1;
  int _msgSeq = 1;

  void seedPet({
    required ChatPetSummary pet,
    required String ownerId,
  }) {
    petsById[pet.id] = pet;
    petOwnerById[pet.id] = ownerId;
  }

  Stream<List<ChatMessage>> streamForRoom(String roomId, String userId) {
    final room = roomsById[roomId];
    if (room == null || !room.isParticipant(userId)) {
      return Stream<List<ChatMessage>>.error(
        const PostgrestException(
          message: 'RLS menolak akses ke ruang obrolan ini.',
        ),
      );
    }

    final controller = _controllers.putIfAbsent(
      roomId,
      () => StreamController<List<ChatMessage>>.broadcast(),
    );

    late StreamController<List<ChatMessage>> scoped;
    StreamSubscription<List<ChatMessage>>? sub;
    scoped = StreamController<List<ChatMessage>>(
      onListen: () {
        scoped.add(List<ChatMessage>.from(messagesByRoom[roomId] ?? const []));
        sub = controller.stream.listen(
          scoped.add,
          onError: scoped.addError,
        );
      },
      onCancel: () => sub?.cancel(),
    );
    return scoped.stream;
  }

  ChatRoom getOrCreateRoom({
    required String petId,
    required String buyerId,
  }) {
    final pet = petsById[petId];
    final ownerId = petOwnerById[petId];
    if (pet == null || ownerId == null) {
      throw const PostgrestException(message: 'Data hewan tidak ditemukan.');
    }
    if (ownerId == buyerId) {
      throw const PostgrestException(
        message: 'Anda tidak dapat memulai obrolan dengan hewan milik Anda sendiri.',
      );
    }

    for (final existing in roomsById.values) {
      if (existing.petId == petId &&
          existing.buyerId == buyerId &&
          existing.sellerId == ownerId) {
        return existing;
      }
    }

    final room = ChatRoom(
      id: 'room-${_roomSeq++}',
      petId: petId,
      buyerId: buyerId,
      sellerId: ownerId,
      createdAt: DateTime.now(),
      pet: pet,
    );
    roomsById[room.id] = room;
    messagesByRoom[room.id] = [];
    return room;
  }

  ChatMessage addMessage({
    required String roomId,
    required String senderId,
    required String content,
  }) {
    final room = roomsById[roomId];
    if (room == null || !room.isParticipant(senderId)) {
      throw const PostgrestException(
        message: 'RLS menolak pengiriman pesan oleh non-peserta.',
      );
    }

    final message = ChatMessage(
      id: 'msg-${_msgSeq++}',
      roomId: roomId,
      senderId: senderId,
      content: content.trim(),
      createdAt: DateTime.now(),
    );

    final list = messagesByRoom.putIfAbsent(roomId, () => []);
    list.add(message);

    roomsById[roomId] = room.copyWith(
      lastMessage: message.content,
      lastMessageAt: message.createdAt,
    );

    _controllers[roomId]?.add(List<ChatMessage>.from(list));
    return message;
  }

  Future<void> dispose() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }
}

class FakeChatRepository implements BaseChatRepository {
  FakeChatRepository({
    required this.backend,
    required this.activeUserId,
  });

  final FakeChatBackend backend;
  String? activeUserId;
  bool simulateOffline = false;
  int sendMessageCalls = 0;

  @override
  String? get currentUserId => activeUserId;

  String _requireUser() {
    if (activeUserId == null || activeUserId!.isEmpty) {
      throw const AuthException('Sesi login tidak ditemukan.');
    }
    return activeUserId!;
  }

  @override
  Future<List<ChatRoom>> fetchChatRooms() async {
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }
    final userId = _requireUser();
    final filtered = backend.roomsById.values
        .where((room) => room.isParticipant(userId))
        .toList()
      ..sort((a, b) => b.sortTimestamp.compareTo(a.sortTimestamp));
    return filtered;
  }

  @override
  Future<ChatRoom> getOrCreateChatRoom({required String petId}) async {
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }
    final userId = _requireUser();
    return backend.getOrCreateRoom(petId: petId, buyerId: userId);
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String roomId) {
    if (simulateOffline) {
      return Stream<List<ChatMessage>>.error(
        const SocketException('Failed host lookup'),
      );
    }
    final userId = _requireUser();
    return backend.streamForRoom(roomId, userId);
  }

  @override
  Future<ChatMessage> sendMessage({
    required String roomId,
    required String content,
  }) async {
    sendMessageCalls++;
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }
    final userId = _requireUser();
    return backend.addMessage(
      roomId: roomId,
      senderId: userId,
      content: content,
    );
  }
}

void main() {
  const samplePet = ChatPetSummary(
    id: 'pet-1',
    name: 'Mochi Persia',
    category: 'Kucing',
    listingType: 'sale',
    price: 750000,
    status: 'available',
    province: 'Bali',
    city: 'Kota Denpasar',
  );

  late FakeChatBackend backend;
  late FakeChatRepository repoBuyerA;
  late FakeChatRepository repoSellerB;
  late FakeChatRepository repoOutsiderC;
  late ChatProvider providerA;
  late ChatProvider providerB;
  late ChatProvider providerC;

  setUp(() {
    backend = FakeChatBackend();
    backend.seedPet(pet: samplePet, ownerId: 'user-b');

    repoBuyerA = FakeChatRepository(backend: backend, activeUserId: 'user-a');
    repoSellerB = FakeChatRepository(backend: backend, activeUserId: 'user-b');
    repoOutsiderC = FakeChatRepository(
      backend: backend,
      activeUserId: 'user-c',
    );

    providerA = ChatProvider(repoBuyerA);
    providerB = ChatProvider(repoSellerB);
    providerC = ChatProvider(repoOutsiderC);
  });

  tearDown(() async {
    providerA.dispose();
    providerB.dispose();
    providerC.dispose();
    await backend.dispose();
  });

  group('T12 — Daftar Ruang Obrolan & Isolasi RLS', () {
    test('Akun A membuat ruang chat, Akun B melihatnya, Akun C tidak dapat melihat',
        () async {
      final createdRoom = await providerA.openOrCreateRoomForPet(samplePet.id);
      expect(createdRoom, isNotNull);
      expect(createdRoom!.buyerId, 'user-a');
      expect(createdRoom.sellerId, 'user-b');
      expect(createdRoom.pet?.name, 'Mochi Persia');

      final loadedB = await providerB.loadRooms();
      expect(loadedB, isTrue);
      expect(providerB.rooms.length, 1);
      expect(providerB.rooms.first.id, createdRoom.id);

      final loadedC = await providerC.loadRooms();
      expect(loadedC, isTrue);
      expect(providerC.rooms, isEmpty);
    });

    test('pemilik hewan tidak dapat membuat ruang chat dengan hewannya sendiri',
        () async {
      final room = await providerB.openOrCreateRoomForPet(samplePet.id);
      expect(room, isNull);
      expect(providerB.roomsErrorMessage, contains('milik Anda sendiri'));
    });

    test('Akun C ditolak saat mencoba membaca stream ruang chat milik A dan B',
        () async {
      final room = await providerA.openOrCreateRoomForPet(samplePet.id);
      expect(room, isNotNull);

      providerC.openRoom(room!);
      await Future<void>.delayed(Duration.zero);

      expect(providerC.messages, isEmpty);
      expect(providerC.chatErrorMessage, contains('RLS menolak'));
    });
  });

  group('T12 — Real-Time Messaging, Validasi & Offline Handling', () {
    test('pesan yang dikirim Akun A langsung muncul real-time di Akun B tanpa refresh',
        () async {
      final room = await providerA.openOrCreateRoomForPet(samplePet.id);
      expect(room, isNotNull);

      await providerB.loadRooms();
      providerB.openRoom(room!);
      await Future<void>.delayed(Duration.zero);
      expect(providerB.messages, isEmpty);

      final sent = await providerA.sendMessage('Halo, apakah Mochi masih tersedia?');
      await Future<void>.delayed(Duration.zero);

      expect(sent, isTrue);
      expect(providerA.messages.length, 1);
      expect(providerB.messages.length, 1);
      expect(
        providerB.messages.first.content,
        'Halo, apakah Mochi masih tersedia?',
      );
      expect(
        providerB.rooms.first.lastMessage,
        'Halo, apakah Mochi masih tersedia?',
      );
    });

    test('validasi menolak pesan kosong atau melebihi batas maksimal karakter',
        () async {
      final room = await providerA.openOrCreateRoomForPet(samplePet.id);
      expect(room, isNotNull);

      final emptyResult = await providerA.sendMessage('    ');
      expect(emptyResult, isFalse);
      expect(providerA.chatErrorMessage, contains('tidak boleh kosong'));

      final tooLong = await providerA.sendMessage('a' * 1001);
      expect(tooLong, isFalse);
      expect(providerA.chatErrorMessage, contains('terlalu panjang'));
      expect(repoBuyerA.sendMessageCalls, 0);
    });

    test('kondisi offline pada loadRooms dan sendMessage ditangani ramah tanpa crash',
        () async {
      repoBuyerA.simulateOffline = true;
      final loadResult = await providerA.loadRooms();
      expect(loadResult, isFalse);
      expect(providerA.roomsErrorMessage, contains('koneksi internet'));

      repoBuyerA.simulateOffline = false;
      final room = await providerA.openOrCreateRoomForPet(samplePet.id);
      expect(room, isNotNull);

      repoBuyerA.simulateOffline = true;
      final sendResult = await providerA.sendMessage('Tes saat offline');
      expect(sendResult, isFalse);
      expect(providerA.chatErrorMessage, contains('koneksi internet'));
    });
  });

  group('T12 — Widget Test ChatRoomScreen', () {
    testWidgets('menampilkan kartu konteks hewan dan bisa mengirim pesan',
        (tester) async {
      final room = await providerA.openOrCreateRoomForPet(samplePet.id);
      expect(room, isNotNull);

      await tester.pumpWidget(
        ChangeNotifierProvider<ChatProvider>.value(
          value: providerA,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ChatRoomScreen(room: room!),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Kartu konteks hewan tampil di atas ruang chat.
      expect(find.text('Mochi Persia'), findsWidgets);
      expect(find.text('DIJUAL'), findsOneWidget);
      expect(find.textContaining('Rp 750.000'), findsOneWidget);

      // Kirim pesan dari input bar.
      await tester.enterText(find.byType(TextField), 'Sudah vaksin lengkap?');
      await tester.tap(find.byTooltip('Kirim pesan'));
      await tester.pumpAndSettle();

      expect(find.text('Sudah vaksin lengkap?'), findsOneWidget);
    });
  });
}
