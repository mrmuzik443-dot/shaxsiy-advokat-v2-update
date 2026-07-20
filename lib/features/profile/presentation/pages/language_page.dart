import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/profile/data/models/user_profile.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/providers/profile_providers.dart';
import 'package:shaxsiy_advokat_v2/features/profile/presentation/utils/profile_stream_utils.dart';

class LanguagePage extends ConsumerStatefulWidget {
  const LanguagePage({super.key});

  @override
  ConsumerState<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends ConsumerState<LanguagePage> {
  Stream<UserProfile?>? _profileStream;

  static const _languages = [
    _LanguageOption(code: 'uz', label: 'O\'zbekcha'),
  ];

  Stream<UserProfile?> get _stream =>
      _profileStream ??=
          ref.read(profileRepositoryProvider).watchCurrentUserProfile();

  Future<void> _selectLanguage(String code) async {
    try {
      await ref.read(profileRepositoryProvider).updateLanguage(code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Til saqlandi'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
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
          'Ilova tili',
          style: TextStyle(
            color: HomeColors.titleText,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: HomeColors.titleText),
      ),
      body: StreamBuilder<UserProfile?>(
        stream: _stream,
        builder: (context, snapshot) {
          if (isProfileStreamLoading(snapshot)) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }

          final currentLanguage = snapshot.data?.language ?? 'uz';

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _languages.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final language = _languages[index];
              final selected = currentLanguage == language.code;

              return Material(
                color: HomeColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    language.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_circle_rounded,
                          color: HomeColors.burgundy)
                      : null,
                  onTap: selected ? null : () => _selectLanguage(language.code),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LanguageOption {
  const _LanguageOption({
    required this.code,
    required this.label,
  });

  final String code;
  final String label;
}
