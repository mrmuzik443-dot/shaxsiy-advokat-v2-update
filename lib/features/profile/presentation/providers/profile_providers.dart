import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/repositories/firestore_profile_repository.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/repositories/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return FirestoreProfileRepository();
});
