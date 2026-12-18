import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/chat_repository.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/chat_room.dart';

/// State management untuk Daftar Ruang Obrolan & In-App Realtime Chat (T12).
class ChatProvider extends ChangeNotifier {
  ChatProvider(this._repository);

  static const int maxMessageLength = 1000;

  final BaseChatRepository _repository;

  List<ChatRoom> _rooms = const [];
  bool _isLoadingRooms = false;
  bool _isOpeningRoom = false;
  String? _roomsErrorMessage;

  ChatRoom? _activeRoom;
  List<ChatMessage> _messages = const [];
  bool _isLoadingMessages = false;
  bool _isSendingMessage = false;
  String? _streamErrorMessage;
  String? _sendErrorMessage;

  StreamSubscription<List<ChatMessage>>? _messagesSubscription;

  String? get currentUserId => _repository.currentUserId;
  List<ChatRoom> get rooms => _rooms;
  bool get isLoadingRooms => _isLoadingRooms;
  bool get isOpeningRoom => _isOpeningRoom;
  String? get roomsErrorMessage => _roomsErrorMessage;

  ChatRoom? get activeRoom => _activeRoom;
  List<ChatMessage> get messages => _messages;
  bool get isLoadingMessages => _isLoadingMessages;
  bool get isSendingMessage => _isSendingMessage;
  String? get chatErrorMessage => _sendErrorMessage ?? _streamErrorMessage;

  void clearErrors() {
    if (_roomsErrorMessage != null ||
        _streamErrorMessage != null ||
        _sendErrorMessage != null) {
      _roomsErrorMessage = null;
      _streamErrorMessage = null;
      _sendErrorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> loadRooms() async {
    _isLoadingRooms = true;
    _roomsErrorMessage = null;
    notifyListeners();

    try {
      _rooms = await _repository.fetchChatRooms();
      _roomsErrorMessage = null;
      return true;
    } on AuthException catch (e) {
      _roomsErrorMessage = e.message.isNotEmpty
          ? e.message
          : 'Silakan masuk untuk melihat daftar obrolan.';
      return false;
    } on PostgrestException catch (e) {
      _roomsErrorMessage = e.message.isNotEmpty
          ? 'Gagal memuat obrolan: ${e.message}'
          : 'Gagal memuat daftar obrolan dari server.';
      return false;
    } on SocketException {
      _roomsErrorMessage =
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      return false;
    } on TimeoutException {
      _roomsErrorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (e) {
      _roomsErrorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _isLoadingRooms = false;
      notifyListeners();
    }
  }

  Future<ChatRoom?> openOrCreateRoomForPet(String petId) async {
    if (petId.trim().isEmpty) {
      _roomsErrorMessage = 'ID hewan tidak valid untuk membuka obrolan.';
      notifyListeners();
      return null;
    }

    _isOpeningRoom = true;
    _roomsErrorMessage = null;
    notifyListeners();

    try {
      final room = await _repository.getOrCreateChatRoom(petId: petId.trim());
      final existingIndex = _rooms.indexWhere((r) => r.id == room.id);
      if (existingIndex == -1) {
        _rooms = [room, ..._rooms];
      } else {
        final updated = List<ChatRoom>.from(_rooms);
        updated[existingIndex] = room;
        _rooms = updated;
      }
      openRoom(room);
      return room;
    } on AuthException catch (e) {
      _roomsErrorMessage = e.message.isNotEmpty
          ? e.message
          : 'Silakan masuk untuk memulai obrolan.';
      return null;
    } on PostgrestException catch (e) {
      _roomsErrorMessage = e.message.isNotEmpty
          ? e.message
          : 'Gagal membuka ruang obrolan.';
      return null;
    } on SocketException {
      _roomsErrorMessage =
          'Tidak ada koneksi internet. Obrolan tidak dapat dibuka saat offline.';
      return null;
    } on TimeoutException {
      _roomsErrorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return null;
    } catch (e) {
      _roomsErrorMessage = _mapUnexpectedError(e);
      return null;
    } finally {
      _isOpeningRoom = false;
      notifyListeners();
    }
  }

  void openRoom(ChatRoom room) {
    _messagesSubscription?.cancel();
    _activeRoom = room;
    _messages = const [];
    _isLoadingMessages = true;
    _streamErrorMessage = null;
    _sendErrorMessage = null;
    notifyListeners();

    _messagesSubscription = _repository.watchMessages(room.id).listen(
      (incomingMessages) {
        _messages = incomingMessages;
        _isLoadingMessages = false;
        _streamErrorMessage = null;

        if (incomingMessages.isNotEmpty) {
          final latest = incomingMessages.last;
          _updateRoomPreview(room.id, latest);
        }
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingMessages = false;
        if (error is SocketException) {
          _streamErrorMessage =
              'Koneksi real-time terputus. Periksa jaringan internet Anda.';
        } else if (error is PostgrestException) {
          _streamErrorMessage = error.message.isNotEmpty
              ? error.message
              : 'Tidak memiliki akses ke ruang obrolan ini.';
        } else {
          _streamErrorMessage = _mapUnexpectedError(error);
        }
        notifyListeners();
      },
    );
  }

  void closeActiveRoom() {
    _messagesSubscription?.cancel();
    _messagesSubscription = null;
    _activeRoom = null;
    _messages = const [];
    _isLoadingMessages = false;
    _streamErrorMessage = null;
    _sendErrorMessage = null;
    notifyListeners();
  }

  Future<bool> sendMessage(String rawContent) async {
    final room = _activeRoom;
    if (room == null) {
      _sendErrorMessage = 'Tidak ada ruang obrolan yang aktif.';
      notifyListeners();
      return false;
    }

    final trimmed = rawContent.trim();
    if (trimmed.isEmpty) {
      _sendErrorMessage = 'Pesan tidak boleh kosong.';
      notifyListeners();
      return false;
    }

    if (trimmed.length > maxMessageLength) {
      _sendErrorMessage =
          'Pesan terlalu panjang (maksimal $maxMessageLength karakter).';
      notifyListeners();
      return false;
    }

    _isSendingMessage = true;
    _sendErrorMessage = null;
    notifyListeners();

    try {
      final sent = await _repository.sendMessage(
        roomId: room.id,
        content: trimmed,
      );

      final alreadyExists = _messages.any((m) => m.id == sent.id);
      if (!alreadyExists) {
        _messages = [..._messages, sent];
      }
      _updateRoomPreview(room.id, sent);
      _sendErrorMessage = null;
      return true;
    } on AuthException catch (e) {
      _sendErrorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi login berakhir. Silakan masuk kembali.';
      return false;
    } on PostgrestException catch (e) {
      _sendErrorMessage = e.message.isNotEmpty
          ? 'Gagal mengirim pesan: ${e.message}'
          : 'Gagal mengirim pesan ke ruang obrolan.';
      return false;
    } on SocketException {
      _sendErrorMessage =
          'Tidak ada koneksi internet. Pesan gagal dikirim.';
      return false;
    } on TimeoutException {
      _sendErrorMessage = 'Koneksi habis waktu. Coba kirim ulang pesan.';
      return false;
    } catch (e) {
      _sendErrorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _isSendingMessage = false;
      notifyListeners();
    }
  }

  void clearAll() {
    _messagesSubscription?.cancel();
    _messagesSubscription = null;
    _rooms = const [];
    _activeRoom = null;
    _messages = const [];
    _isLoadingRooms = false;
    _isOpeningRoom = false;
    _isLoadingMessages = false;
    _isSendingMessage = false;
    _roomsErrorMessage = null;
    _streamErrorMessage = null;
    _sendErrorMessage = null;
    notifyListeners();
  }

  void _updateRoomPreview(String roomId, ChatMessage latest) {
    final index = _rooms.indexWhere((r) => r.id == roomId);
    if (index == -1) return;

    final updated = List<ChatRoom>.from(_rooms);
    updated[index] = updated[index].copyWith(
      lastMessage: latest.content,
      lastMessageAt: latest.createdAt,
    );
    updated.sort((a, b) => b.sortTimestamp.compareTo(a.sortTimestamp));
    _rooms = updated;
  }

  String _mapUnexpectedError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('failed to fetch') ||
        text.contains('clientexception') ||
        text.contains('network') ||
        text.contains('connection refused') ||
        text.contains('connection reset')) {
      return 'Tidak dapat terhubung ke server. Pastikan koneksi internet aktif.';
    }
    return 'Terjadi kesalahan pada layanan obrolan. Silakan coba lagi.';
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    super.dispose();
  }
}
