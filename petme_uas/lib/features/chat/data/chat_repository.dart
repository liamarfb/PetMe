import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'models/chat_message.dart';
import 'models/chat_room.dart';

/// Kontrak abstrak untuk layanan daftar obrolan dan in-app realtime chat (T12).
abstract class BaseChatRepository {
  String? get currentUserId;

  Future<List<ChatRoom>> fetchChatRooms();

  Future<ChatRoom> getOrCreateChatRoom({required String petId});

  Stream<List<ChatMessage>> watchMessages(String roomId);

  Future<ChatMessage> sendMessage({
    required String roomId,
    required String content,
  });
}

/// Implementasi chat real-time menggunakan Supabase PostgREST, RPC, & Realtime.
/// Hak akses ruang dan pesan ditegakkan oleh RLS di PostgreSQL.
class ChatRepository implements BaseChatRepository {
  ChatRepository({SupabaseClient? supabaseClient}) : _client = supabaseClient;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  static const String _roomSelectColumns =
      'id, pet_id, buyer_id, seller_id, created_at, '
      'pets(id, name, category, listing_type, price, status, province, city, images)';

  @override
  String? get currentUserId => _supabase.auth.currentUser?.id;

  String _requireUserId() {
    final userId = currentUserId;
    if (userId == null || userId.isEmpty) {
      throw const AuthException(
        'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }
    return userId;
  }

  @override
  Future<List<ChatRoom>> fetchChatRooms() async {
    _requireUserId();

    final roomRows = await _supabase
        .from('chat_rooms')
        .select(_roomSelectColumns)
        .order('created_at', ascending: false);

    final rooms = (roomRows as List<dynamic>)
        .map((row) => ChatRoom.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();

    if (rooms.isEmpty) return const [];

    final roomIds = rooms.map((r) => r.id).toList();
    final recentMessages = await _supabase
        .from('messages')
        .select('id, room_id, sender_id, content, created_at')
        .inFilter('room_id', roomIds)
        .order('created_at', ascending: false);

    final latestByRoom = <String, ChatMessage>{};
    for (final row in (recentMessages as List<dynamic>)) {
      final msg = ChatMessage.fromMap(Map<String, dynamic>.from(row as Map));
      latestByRoom.putIfAbsent(msg.roomId, () => msg);
    }

    final enriched = rooms.map((room) {
      final last = latestByRoom[room.id];
      if (last == null) return room;
      return room.copyWith(
        lastMessage: last.content,
        lastMessageAt: last.createdAt,
      );
    }).toList();

    enriched.sort((a, b) => b.sortTimestamp.compareTo(a.sortTimestamp));
    return enriched;
  }

  @override
  Future<ChatRoom> getOrCreateChatRoom({required String petId}) async {
    _requireUserId();

    final rpcResult = await _supabase.rpc(
      'get_or_create_chat_room',
      params: {'p_pet_id': petId},
    );

    final rawRoom = Map<String, dynamic>.from(rpcResult as Map);
    final roomId = rawRoom['id']?.toString() ?? '';

    final fullRoom = await _supabase
        .from('chat_rooms')
        .select(_roomSelectColumns)
        .eq('id', roomId)
        .single();

    return ChatRoom.fromMap(Map<String, dynamic>.from(fullRoom));
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String roomId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map((row) => ChatMessage.fromMap(Map<String, dynamic>.from(row)))
              .toList(),
        );
  }

  @override
  Future<ChatMessage> sendMessage({
    required String roomId,
    required String content,
  }) async {
    final userId = _requireUserId();
    final response = await _supabase
        .from('messages')
        .insert({
          'room_id': roomId,
          'sender_id': userId,
          'content': content.trim(),
        })
        .select()
        .single();

    return ChatMessage.fromMap(Map<String, dynamic>.from(response));
  }
}
