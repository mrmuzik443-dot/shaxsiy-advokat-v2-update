import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/constants/app_config_collections.dart';
import 'package:shaxsiy_advokat_v2/features/app_update/data/models/force_update_config.dart';

class FirestoreForceUpdateRepository {
  FirestoreForceUpdateRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Loads `app_config/force_update` from the server first (avoids stale cache
  /// with an outdated latestVersion). Falls back to cache if offline.
  Future<ForceUpdateConfig?> fetchConfig() async {
    final ref = _firestore
        .collection(AppConfigCollections.collection)
        .doc(AppConfigCollections.forceUpdateDocument);

    try {
      final serverSnap =
          await ref.get(const GetOptions(source: Source.server));
      if (!serverSnap.exists || serverSnap.data() == null) {
        debugPrint('FORCE_UPDATE: Firestore loaded=false (missing on server)');
        return null;
      }
      debugPrint('FORCE_UPDATE: Firestore loaded=true (server)');
      return ForceUpdateConfig.fromFirestore(serverSnap.data()!);
    } catch (serverError) {
      debugPrint('FORCE_UPDATE: server read failed: $serverError');
      try {
        final cacheSnap =
            await ref.get(const GetOptions(source: Source.cache));
        if (!cacheSnap.exists || cacheSnap.data() == null) {
          debugPrint('FORCE_UPDATE: Firestore loaded=false (cache empty)');
          return null;
        }
        debugPrint('FORCE_UPDATE: Firestore loaded=true (cache fallback)');
        return ForceUpdateConfig.fromFirestore(cacheSnap.data()!);
      } catch (cacheError) {
        debugPrint('FORCE_UPDATE: cache read failed: $cacheError');
        return null;
      }
    }
  }
}
