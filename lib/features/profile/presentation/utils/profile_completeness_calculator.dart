import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';

abstract final class ProfileCompletenessCalculator {
  static int calculate(UserProfile profile) {
    final fields = [
      profile.firstName,
      profile.lastName,
      profile.phone,
      profile.photoUrl,
      profile.email,
      profile.region,
      profile.district,
      profile.gender,
      profile.birthDate?.toIso8601String() ?? '',
      profile.address,
    ];

    final filled = fields.where((value) => value.trim().isNotEmpty).length;
    return ((filled / fields.length) * 100).round();
  }
}
