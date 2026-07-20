import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/core/constants/user_roles.dart';
import 'package:shaxsiy_advokat_v2/features/case/data/constants/case_collections.dart';
import 'package:shaxsiy_advokat_v2/features/chat/data/constants/chat_constants.dart';
import 'package:shaxsiy_advokat_v2/features/developer/data/exceptions/developer_reset_exception.dart';
import 'package:shaxsiy_advokat_v2/features/developer/data/models/client_reset_result.dart';
import 'package:shaxsiy_advokat_v2/features/rating/data/constants/rating_collections.dart';

/// MVP developer utility — removes **activity data only** for one client uid.
///
/// Keeps intact: `users/{uid}`, Firebase Auth, profile, settings, phone, photo.
///
/// Never deletes lawyers or other clients. Requires an explicit [clientId].
/// Intended for manual QA / future Admin Panel integration — no UI here.
class TestUserResetService {
  TestUserResetService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _usersCollection = 'users';
  static const _lawyersCollection = 'lawyers';
  static const _notificationsCollection = 'notifications';
  static const _calendarEventsCollection = 'calendar_events';
  static const _aiConversationsCollection = 'ai_conversations';
  static const _aiMessagesCollection = 'ai_messages';
  static const _tasksSubcollection = 'tasks';

  /// Firestore batch write limit is 500; stay below for headroom.
  static const _pageSize = 450;

  /// Deletes every activity document owned by [clientId] and returns counts.
  ///
  /// Throws [DeveloperResetException] when [clientId] is empty, the uid
  /// belongs to a lawyer, or no `users/{clientId}` document exists.
  Future<ClientResetResult> resetClientActivity(String clientId) async {
    final uid = clientId.trim();
    await _assertSafeClientTarget(uid);

    final counts = <String, int>{};

    final caseIds = await _collectDocIds(
      _firestore
          .collection(CaseCollections.legalRequests)
          .where('clientId', isEqualTo: uid),
    );

    // Subcollections under each case must go before the parent case doc.
    counts['tasks'] = await _deleteTasksForCases(caseIds);

    final conversationIds = <String>{
      ...await _collectDocIds(
        _firestore
            .collection(ChatCollections.conversations)
            .where('clientId', isEqualTo: uid),
      ),
      ...caseIds,
    };

    counts['messages'] =
        await _deleteMessagesForConversations(conversationIds.toList());
    counts[ChatCollections.conversations] =
        await _deleteDocRefs(_conversationRefs(conversationIds));

    counts[CaseCollections.payments] =
        await _deleteWhereField(CaseCollections.payments, 'clientId', uid);

    counts[RatingCollections.ratings] = await _deleteWhereField(
      RatingCollections.ratings,
      'clientId',
      uid,
    );

    counts['${_notificationsCollection}_userId'] = await _deleteWhereField(
      _notificationsCollection,
      'userId',
      uid,
    );
    counts['${_notificationsCollection}_recipientUid'] =
        await _deleteWhereField(
      _notificationsCollection,
      'recipientUid',
      uid,
    );

    // Forward-compatible: clients may gain calendar rows keyed by userId.
    counts[_calendarEventsCollection] = await _deleteWhereField(
      _calendarEventsCollection,
      'userId',
      uid,
    );

    final aiConversationIds = await _collectDocIds(
      _firestore
          .collection(_aiConversationsCollection)
          .where('userId', isEqualTo: uid),
    );
    counts[_aiMessagesCollection] =
        await _deleteAiMessages(aiConversationIds);
    counts[_aiConversationsCollection] =
        await _deleteDocRefs(_docRefs(_aiConversationsCollection, aiConversationIds));

    counts[CaseCollections.legalRequests] =
        await _deleteDocRefs(_caseRefs(caseIds));

    return ClientResetResult(clientId: uid, deletedCounts: counts);
  }

  Future<void> _assertSafeClientTarget(String uid) async {
    if (uid.isEmpty) {
      throw const DeveloperResetException(
        'clientId is required — bulk delete of all users is not allowed.',
      );
    }

    final lawyerDoc =
        await _firestore.collection(_lawyersCollection).doc(uid).get();
    if (lawyerDoc.exists) {
      throw DeveloperResetException(
        'Refusing to reset uid=$uid — lawyers collection document exists.',
      );
    }

    final userDoc = await _firestore.collection(_usersCollection).doc(uid).get();
    if (!userDoc.exists) {
      throw DeveloperResetException(
        'Refusing to reset uid=$uid — users/$uid does not exist.',
      );
    }

    final role = userDoc.data()?['role'] as String? ?? '';
    if (role == UserRoles.lawyer) {
      throw DeveloperResetException(
        'Refusing to reset uid=$uid — user role is ${UserRoles.lawyer}.',
      );
    }
  }

  Future<int> _deleteTasksForCases(List<String> caseIds) async {
    var total = 0;
    for (final caseId in caseIds) {
      total += await _deleteCollection(
        _firestore
            .collection(CaseCollections.legalRequests)
            .doc(caseId)
            .collection(_tasksSubcollection),
      );
    }
    return total;
  }

  Future<int> _deleteMessagesForConversations(List<String> conversationIds) async {
    var total = 0;
    for (final conversationId in conversationIds) {
      total += await _deleteCollection(
        _firestore
            .collection(ChatCollections.conversations)
            .doc(conversationId)
            .collection(ChatCollections.messages),
      );
    }
    return total;
  }

  Future<int> _deleteAiMessages(List<String> conversationIds) async {
    if (conversationIds.isEmpty) return 0;

    var total = 0;
    // Firestore `whereIn` supports at most 30 values per query.
    for (var i = 0; i < conversationIds.length; i += 30) {
      final end = (i + 30 > conversationIds.length)
          ? conversationIds.length
          : i + 30;
      final chunk = conversationIds.sublist(i, end);
      total += await _deleteWhereInField(
        _aiMessagesCollection,
        'conversationId',
        chunk,
      );
    }
    return total;
  }

  Future<int> _deleteWhereField(
    String collection,
    String field,
    String value,
  ) async {
    return _deleteQuery(
      _firestore.collection(collection).where(field, isEqualTo: value),
    );
  }

  Future<int> _deleteWhereInField(
    String collection,
    String field,
    List<String> values,
  ) async {
    if (values.isEmpty) return 0;
    return _deleteQuery(
      _firestore.collection(collection).where(field, whereIn: values),
    );
  }

  Future<List<String>> _collectDocIds(Query<Map<String, dynamic>> query) async {
    final ids = <String>[];
    QueryDocumentSnapshot<Map<String, dynamic>>? lastDoc;

    while (true) {
      var paged = query.limit(_pageSize);
      if (lastDoc != null) {
        paged = paged.startAfterDocument(lastDoc);
      }

      final snapshot = await paged.get();
      if (snapshot.docs.isEmpty) break;

      ids.addAll(snapshot.docs.map((doc) => doc.id));
      lastDoc = snapshot.docs.last;

      if (snapshot.docs.length < _pageSize) break;
    }

    return ids;
  }

  Future<int> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    return _deleteQuery(collection);
  }

  Future<int> _deleteQuery(Query<Map<String, dynamic>> query) async {
    var total = 0;

    while (true) {
      final snapshot = await query.limit(_pageSize).get();
      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      total += snapshot.docs.length;

      if (snapshot.docs.length < _pageSize) break;
    }

    return total;
  }

  Future<int> _deleteDocRefs(List<DocumentReference<Map<String, dynamic>>> refs) async {
    if (refs.isEmpty) return 0;

    var total = 0;
    for (var i = 0; i < refs.length; i += _pageSize) {
      final end =
          (i + _pageSize > refs.length) ? refs.length : i + _pageSize;
      final chunk = refs.sublist(i, end);
      final batch = _firestore.batch();
      for (final ref in chunk) {
        batch.delete(ref);
      }
      await batch.commit();
      total += chunk.length;
    }
    return total;
  }

  List<DocumentReference<Map<String, dynamic>>> _caseRefs(List<String> ids) {
    return ids
        .map(
          (id) => _firestore.collection(CaseCollections.legalRequests).doc(id),
        )
        .toList();
  }

  List<DocumentReference<Map<String, dynamic>>> _conversationRefs(
    Set<String> ids,
  ) {
    return ids
        .map(
          (id) =>
              _firestore.collection(ChatCollections.conversations).doc(id),
        )
        .toList();
  }

  List<DocumentReference<Map<String, dynamic>>> _docRefs(
    String collection,
    List<String> ids,
  ) {
    return ids.map((id) => _firestore.collection(collection).doc(id)).toList();
  }
}

/// Alias for admin-panel naming — same implementation as [TestUserResetService].
typedef DeveloperResetService = TestUserResetService;
