import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';

abstract class ProfileRepository {
  Stream<UserProfile?> watchCurrentUserProfile();

  Future<void> updatePersonalInfo(PersonalInfoUpdate update);

  Future<void> updateNotificationSettings(NotificationSettingsUpdate update);

  Future<void> updateLanguage(String languageCode);

  Future<void> signOut();

  bool get isPhoneAuthentication;
}
