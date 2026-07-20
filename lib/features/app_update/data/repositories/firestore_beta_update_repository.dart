import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/constants/app_config_collections.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/beta_update_config.dart';

class FirestoreBetaUpdateRepository {
  FirestoreBetaUpdateRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Returns null when the document is missing or unreadable (fail-open).
  Future<BetaUpdateConfig?> fetchConfig() async {
    try {
      final snapshot = await _firestore
          .collection(AppConfigCollections.collection)
          .doc(AppConfigCollections.betaUpdateDocument)
          .get();
      if (!snapshot.exists || snapshot.data() == null) return null;
      return BetaUpdateConfig.fromFirestore(snapshot.data()!);
    } catch (_) {
      return null;
    }
  }
}
