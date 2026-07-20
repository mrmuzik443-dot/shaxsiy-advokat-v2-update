import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/providers/profile_providers.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  Stream<UserProfile?>? _profileStream;
  bool _initialized = false;
  bool _pushNotifications = true;
  bool _appNotifications = true;
  bool _marketingNotifications = false;
  bool _isSaving = false;

  Stream<UserProfile?> get _stream =>
      _profileStream ??=
          ref.read(profileRepositoryProvider).watchCurrentUserProfile();

  void _populate(UserProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _pushNotifications = profile.pushNotifications;
    _appNotifications = profile.appNotifications;
    _marketingNotifications = profile.marketingNotifications;
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(profileRepositoryProvider).updateNotificationSettings(
            NotificationSettingsUpdate(
              pushNotifications: _pushNotifications,
              appNotifications: _appNotifications,
              marketingNotifications: _marketingNotifications,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sozlamalar saqlandi'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        elevation: 0,
        title: const Text(
          'Bildirishnomalar',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Saqlash'),
          ),
        ],
      ),
      body: StreamBuilder<UserProfile?>(
        stream: _stream,
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }

          final profile = snapshot.data;
          if (profile != null) _populate(profile);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SwitchTile(
                title: 'Push notifications',
                value: _pushNotifications,
                onChanged: (value) => setState(() => _pushNotifications = value),
              ),
              const SizedBox(height: 8),
              _SwitchTile(
                title: 'Application notifications',
                value: _appNotifications,
                onChanged: (value) => setState(() => _appNotifications = value),
              ),
              const SizedBox(height: 8),
              _SwitchTile(
                title: 'Marketing notifications',
                value: _marketingNotifications,
                onChanged: (value) =>
                    setState(() => _marketingNotifications = value),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: SwitchListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        value: value,
        activeThumbColor: HomeColors.burgundy,
        onChanged: onChanged,
      ),
    );
  }
}
