import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ChatLoginUser {
  final String idUser;
  final String namaUser;
  final String role;

  ChatLoginUser({
    required this.idUser,
    required this.namaUser,
    required this.role,
  });
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final String message;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.message,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversationId': conversationId,
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      senderName: json['senderName']?.toString() ?? '',
      receiverId: json['receiverId']?.toString() ?? '',
      receiverName: json['receiverName']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ChatService {
  static const String _keyIdUser = 'chat_login_id_user';
  static const String _keyNamaUser = 'chat_login_nama_user';
  static const String _keyRole = 'chat_login_role';
  static const String _keyMessages = 'chat_messages_storage_v1';

  static Future<void> saveLoginSession({
    required String idUser,
    required String namaUser,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_keyIdUser, idUser);
    await prefs.setString(_keyNamaUser, namaUser);
    await prefs.setString(_keyRole, role);
  }

  static Future<ChatLoginUser?> getLoginSession() async {
    final prefs = await SharedPreferences.getInstance();

    final idUser = prefs.getString(_keyIdUser);
    final namaUser = prefs.getString(_keyNamaUser);
    final role = prefs.getString(_keyRole);

    if (idUser == null || namaUser == null || role == null) {
      return null;
    }

    return ChatLoginUser(idUser: idUser, namaUser: namaUser, role: role);
  }

  static Future<void> clearLoginSession() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_keyIdUser);
    await prefs.remove(_keyNamaUser);
    await prefs.remove(_keyRole);
  }

  static String makeConversationId(String userA, String userB) {
    final ids = [userA, userB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static Future<List<ChatMessage>> getAllMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyMessages);

    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);

    if (decoded is! List) return [];

    return decoded.map((item) {
      return ChatMessage.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  static Future<void> _saveAllMessages(List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      messages.map((message) => message.toJson()).toList(),
    );

    await prefs.setString(_keyMessages, encoded);
  }

  static Future<void> sendMessage({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String receiverName,
    required String message,
  }) async {
    final allMessages = await getAllMessages();

    final now = DateTime.now();
    final conversationId = makeConversationId(senderId, receiverId);

    final newMessage = ChatMessage(
      id: now.microsecondsSinceEpoch.toString(),
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      receiverId: receiverId,
      receiverName: receiverName,
      message: message,
      createdAt: now,
    );

    allMessages.add(newMessage);
    await _saveAllMessages(allMessages);
  }

  static Future<List<ChatMessage>> getConversation({
    required String currentUserId,
    required String otherUserId,
  }) async {
    final allMessages = await getAllMessages();
    final conversationId = makeConversationId(currentUserId, otherUserId);

    final result =
        allMessages.where((message) {
          return message.conversationId == conversationId;
        }).toList();

    result.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return result;
  }

  static Future<void> clearAllMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyMessages);
  }
}
