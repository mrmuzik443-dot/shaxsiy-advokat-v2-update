import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/models/chat_message.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/data/repositories/chat_repository.dart';
import 'package:uuid/uuid.dart';

/// Firestore-backed AI assistant chat repository.
///
/// Reads/writes the dedicated `ai_conversations` and `ai_messages`
/// collections only (kept separate from the case chat `conversations`
/// collection to avoid schema collisions). User messages are saved from the
/// client; assistant messages are expected from Cloud Functions later.
class FirebaseChatRepository implements ChatRepository {
  FirebaseChatRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _uuid = uuid ?? const Uuid();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final Uuid _uuid;

  static const _conversationsCollection = 'ai_conversations';
  static const _messagesCollection = 'ai_messages';

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _firestore.collection(_conversationsCollection);

  CollectionReference<Map<String, dynamic>> get _messages =>
      _firestore.collection(_messagesCollection);

  String get _userId {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Foydalanuvchi avtorizatsiyadan o\'tmagan.');
    }
    return uid;
  }

  @override
  Future<ChatConversation?> getActiveConversation() async {
    try {
      final snapshot = await _conversations
          .where('userId', isEqualTo: _userId)
          .orderBy('updatedAt', descending: true)
          .limit(10)
          .get();

      for (final doc in snapshot.docs) {
        final conversation =
            ChatConversation.fromFirestore(doc.id, doc.data());
        if (conversation.status == ChatConversationStatus.active ||
            conversation.status == ChatConversationStatus.processing) {
          return conversation;
        }
      }
      return null;
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Future<ChatConversation> createConversation() async {
    try {
      final now = DateTime.now();
      final id = _uuid.v4();
      final conversation = ChatConversation(
        id: id,
        userId: _userId,
        createdAt: now,
        updatedAt: now,
        status: ChatConversationStatus.active,
      );

      await _conversations.doc(id).set(conversation.toFirestore());
      return conversation;
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Future<ChatConversation?> getConversation(String conversationId) async {
    try {
      final snapshot = await _conversations.doc(conversationId).get();
      if (!snapshot.exists) return null;
      return ChatConversation.fromFirestore(snapshot.id, snapshot.data()!);
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Stream<ChatConversation?> watchConversation(String conversationId) {
    return _conversations.doc(conversationId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return ChatConversation.fromFirestore(snapshot.id, snapshot.data()!);
    });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _messages
        .where('conversationId', isEqualTo: conversationId)
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
            (doc) => ChatMessage.fromFirestore(doc.id, doc.data()),
          )
          .toList();
    });
  }

  @override
  Future<ChatMessage> saveMessage(ChatMessage message) async {
    if (!message.isUser) {
      throw ArgumentError(
        'Client may only persist user messages. Assistant messages are '
        'written by Cloud Functions.',
      );
    }

    try {
      final batch = _firestore.batch();
      final messageRef = _messages.doc(message.id);
      batch.set(messageRef, message.toFirestore());

      final conversationRef = _conversations.doc(message.conversationId);
      batch.update(conversationRef, {
        'updatedAt': Timestamp.fromDate(message.createdAt),
        'lastMessage': _previewText(message),
      });

      await batch.commit();
      return message;
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Future<ChatMessage> updateMessage(ChatMessage message) async {
    try {
      await _messages.doc(message.id).update(message.toFirestore());
      return message;
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Future<void> deleteMessage(String conversationId, String messageId) async {
    try {
      await _messages.doc(messageId).delete();
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Future<ChatMessage> generateAssistantReply({
    required String conversationId,
    required List<ChatMessage> history,
  }) {
    throw UnsupportedError(
      'Assistant replies are generated by Cloud Functions and written to '
      'Firestore. Client-side generation is not supported.',
    );
  }

  String _previewText(ChatMessage message) {
    if (message.content.isNotEmpty) return message.content;
    if (message.attachments.isNotEmpty) return '📎 ${message.attachments.first.name}';
    return '';
  }

  Exception _mapFirebaseError(FirebaseException error) {
    return Exception(
      error.message ?? 'Chat ma\'lumotlarini saqlashda xatolik yuz berdi.',
    );
  }
}
