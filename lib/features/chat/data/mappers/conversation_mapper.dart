import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/conversation.dart';

class ConversationMapper {
  static Conversation fromFirestore(String id, Map<String, dynamic> data) {
    return Conversation(
      caseId: data['caseId'] as String? ?? id,
      clientId: data['clientId'] as String? ?? '',
      lawyerId: data['lawyerId'] as String? ?? '',
      lastMessage: data['lastMessage'] as String? ?? '',
      lastMessageAt: _readDate(data['lastMessageAt']),
      lastSenderId: data['lastSenderId'] as String?,
      createdAt: _readDate(data['createdAt']),
      updatedAt: _readDate(data['updatedAt']),
    );
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
