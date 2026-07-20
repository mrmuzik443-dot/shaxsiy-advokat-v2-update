import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/chat/data/constants/chat_constants.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/chat_message.dart';

class ChatMessageMapper {
  static ChatMessage fromFirestore(String id, Map<String, dynamic> data) {
    return ChatMessage(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      senderRole: data['senderRole'] as String? ?? '',
      text: data['text'] as String? ?? '',
      attachments: _readStringList(data['attachments']),
      readBy: _readStringList(data['readBy']),
      type: data['type'] as String? ?? ChatMessageTypes.text,
      createdAt: _readDate(data['createdAt']),
    );
  }

  static List<String> _readStringList(Object? value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList();
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
