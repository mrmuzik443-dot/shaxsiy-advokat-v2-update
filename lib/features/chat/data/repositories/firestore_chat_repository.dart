import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/chat/data/constants/chat_constants.dart';
import 'package:shaxsiy_advokat_v2/features/chat/data/mappers/chat_message_mapper.dart';
import 'package:shaxsiy_advokat_v2/features/chat/data/mappers/conversation_mapper.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/entities/conversation.dart';
import 'package:shaxsiy_advokat_v2/features/chat/domain/repositories/chat_repository.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/constants/notification_types.dart';
import 'package:shaxsiy_advokat_v2/features/notifications/data/services/firestore_notification_writer.dart';
import 'package:uuid/uuid.dart';

class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreNotificationWriter? notificationWriter,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _notificationWriter =
            notificationWriter ?? FirestoreNotificationWriter(),
        _uuid = uuid ?? const Uuid();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirestoreNotificationWriter _notificationWriter;
  final Uuid _uuid;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _firestore.collection(ChatCollections.conversations);

  CollectionReference<Map<String, dynamic>> get _cases =>
      _firestore.collection(CaseCollections.legalRequests);

  @override
  Stream<List<ChatMessage>> watchMessages(String caseId) {
    if (caseId.isEmpty) return Stream.value(const []);

    return _conversations
        .doc(caseId)
        .collection(ChatCollections.messages)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ChatMessageMapper.fromFirestore(doc.id, doc.data()),
              )
              .toList(),
        );
  }

  @override
  Stream<Conversation?> watchCaseConversation(String caseId) {
    if (caseId.isEmpty) return Stream.value(null);

    return _conversations.doc(caseId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return ConversationMapper.fromFirestore(snapshot.id, snapshot.data()!);
    });
  }

  @override
  Future<void> sendMessage({
    required String caseId,
    required String clientId,
    required String lawyerId,
    required String senderId,
    required String senderRole,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || caseId.isEmpty) return;

    _assertParticipant(senderId, clientId, lawyerId);

    final messageId = _uuid.v4();
    final conversationRef = _conversations.doc(caseId);
    final caseRef = _cases.doc(caseId);
    final messageRef =
        conversationRef.collection(ChatCollections.messages).doc(messageId);

    // The receiver's unread counter is incremented on the case doc so the
    // cabinet list can show unread badges + last message without extra reads.
    final unreadField = senderId == clientId ? 'unreadLawyer' : 'unreadClient';

    await _firestore.runTransaction((transaction) async {
      final conversationSnapshot = await transaction.get(conversationRef);

      if (!conversationSnapshot.exists) {
        transaction.set(conversationRef, {
          'caseId': caseId,
          'clientId': clientId,
          'lawyerId': lawyerId,
          'lastMessage': trimmed,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': senderId,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(conversationRef, {
          'lastMessage': trimmed,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': senderId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Denormalized summary onto the case doc (single source of truth for
      // the cabinet list). Uses merge so it is safe even if the field is new.
      transaction.set(
        caseRef,
        {
          'lastMessage': trimmed,
          'lastMessageTime': FieldValue.serverTimestamp(),
          'lastSenderId': senderId,
          'lastSenderRole': senderRole,
          'lastActivity': FieldValue.serverTimestamp(),
          unreadField: FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      transaction.set(messageRef, {
        'id': messageId,
        'senderId': senderId,
        'senderRole': senderRole,
        'text': trimmed,
        'attachments': const <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [senderId],
        'type': ChatMessageTypes.text,
      });
    });

    final receiverId = senderId == clientId ? lawyerId : clientId;
    if (receiverId.isNotEmpty) {
      await _notificationWriter.notifyNewMessage(
        receiverId: receiverId,
        caseId: caseId,
        messagePreview: trimmed,
        recipientRole: senderId == clientId
            ? NotificationRoles.lawyer
            : NotificationRoles.client,
      );
    }
  }

  @override
  Future<void> markMessagesAsRead({
    required String caseId,
    required String userId,
  }) async {
    if (caseId.isEmpty || userId.isEmpty) return;

    final messagesSnapshot = await _conversations
        .doc(caseId)
        .collection(ChatCollections.messages)
        .get();

    var batch = _firestore.batch();
    var batchCount = 0;

    for (final doc in messagesSnapshot.docs) {
      final data = doc.data();
      final senderId = data['senderId'] as String? ?? '';
      final readBy = List<String>.from(data['readBy'] ?? const []);

      if (senderId == userId || readBy.contains(userId)) continue;

      batch.update(doc.reference, {
        'readBy': FieldValue.arrayUnion([userId]),
      });
      batchCount++;

      if (batchCount >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        batchCount = 0;
      }
    }

    if (batchCount > 0) {
      await batch.commit();
    }

    // Reset the reader's denormalized unread counter on the case doc.
    final caseSnapshot = await _cases.doc(caseId).get();
    if (caseSnapshot.exists) {
      final data = caseSnapshot.data()!;
      String? unreadField;
      if (data['clientId'] == userId) {
        unreadField = 'unreadClient';
      } else if (data['lawyerId'] == userId) {
        unreadField = 'unreadLawyer';
      }
      if (unreadField != null) {
        await _cases.doc(caseId).set(
          {unreadField: 0},
          SetOptions(merge: true),
        );
      }
    }
  }

  String? get currentUserId => _auth.currentUser?.uid;

  void _assertParticipant(String userId, String clientId, String lawyerId) {
    if (userId != clientId && userId != lawyerId) {
      throw StateError('Foydalanuvchi ushbu chatga kira olmaydi.');
    }
  }
}
