import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_gate.dart';
import 'package:shaxsiy_advokat_v2/features/guest/guest_auth_helper.dart';
import 'package:shaxsiy_advokat_v2/features/legal_request/presentation/pages/legal_request_wizard_page.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/firestore_lawyer_repository.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_profile.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_entry.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_item.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_services.dart';

class LawyerProfilePage extends StatefulWidget {
  LawyerProfilePage({
    super.key,
    required this.lawyerId,
    this.selfView = false,
    FirestoreLawyerRepository? repository,
  }) : _repository = repository ?? FirestoreLawyerRepository();

  final String lawyerId;

  /// When true the page is a read-only self-preview for the lawyer viewing
  /// their own profile: the bookmark icon and the "Advokatga ish topshirish"
  /// action (client-only features) are hidden.
  final bool selfView;
  final FirestoreLawyerRepository _repository;

  @override
  State<LawyerProfilePage> createState() => _LawyerProfilePageState();
}

class _LawyerProfilePageState extends State<LawyerProfilePage> {
  bool _isBookmarked = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      appBar: AppBar(
        backgroundColor: HomeColors.background,
        foregroundColor: HomeColors.titleText,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Advokat profili',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
        actions: [
          if (!widget.selfView)
            IconButton(
              onPressed: () async {
                if (GuestAuthHelper.isGuest) {
                  await GuestAuthHelper.requireAuth(
                    context,
                    GuestPendingAction.saveFavorite,
                    lawyerId: widget.lawyerId,
                  );
                  return;
                }
                setState(() => _isBookmarked = !_isBookmarked);
              },
              icon: Icon(
                _isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_outline_rounded,
                color:
                    _isBookmarked ? HomeColors.burgundy : HomeColors.mutedText,
              ),
            ),
        ],
      ),
      body: StreamBuilder<LawyerProfile?>(
        stream: widget.selfView
            ? widget._repository.watchLawyerProfile(widget.lawyerId)
            : widget._repository.watchApprovedLawyerProfile(widget.lawyerId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _ProfileSkeleton();
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(HomeLayout.screenPadding),
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
              ),
            );
          }

          final profile = snapshot.data;
          if (profile == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(HomeLayout.screenPadding),
                child: Text(
                  'Advokat profili topilmadi yoki hali tasdiqlanmagan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: HomeColors.mutedText,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            );
          }

          return _LawyerProfileBody(
            profile: profile,
            selfView: widget.selfView,
          );
        },
      ),
    );
  }
}

class _LawyerProfileBody extends StatelessWidget {
  const _LawyerProfileBody({
    required this.profile,
    this.selfView = false,
  });

  final LawyerProfile profile;
  final bool selfView;

  String get _initials {
    final parts = profile.fullName.split(' ').where((p) => p.isNotEmpty);
    return parts.map((p) => p[0].toUpperCase()).take(2).join();
  }

  bool get _isPro => profile.isVerified && profile.profileCompletion >= 70;

  Future<void> _openDirectRequest(BuildContext context) async {
    if (GuestAuthHelper.isGuest) {
      await GuestAuthHelper.requireAuth(
        context,
        GuestPendingAction.hireLawyer,
        lawyerId: profile.uid,
        lawyerName: profile.fullName,
        lawyerPhotoUrl: profile.avatarUrl,
      );
      return;
    }

    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LegalRequestWizardPage(
          targetLawyerId: profile.uid,
          targetLawyerName: profile.fullName,
          targetLawyerPhotoUrl: profile.avatarUrl,
        ),
      ),
    );
    // Close the profile and let the home shell open Kabinet → Faol, where the
    // newly created "Taklif yuborildi" case is already visible.
    if (submitted == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              HomeLayout.screenPadding,
              4,
              HomeLayout.screenPadding,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileHeaderCard(
                  profile: profile,
                  initials: _initials,
                  isPro: _isPro,
                ),
                const SizedBox(height: 14),
                _StatsGrid(profile: profile),
                const SizedBox(height: 20),
                _AboutSection(profile: profile),
                const SizedBox(height: 20),
                _ServicesSection(profile: profile),
                const SizedBox(height: 20),
                _AchievementsSection(profile: profile),
              ],
            ),
          ),
        ),
        if (!selfView)
          _BottomActionBar(onPressed: () => _openDirectRequest(context)),
      ],
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.profile,
    required this.initials,
    required this.isPro,
  });

  final LawyerProfile profile;
  final String initials;
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final location = _locationLabel(profile);
    final ratingText = profile.rating > 0
        ? '${profile.rating.toStringAsFixed(1)}${profile.reviewCount > 0 ? ' (${profile.reviewCount} ta fikr)' : ''}'
        : 'Yangi advokat';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: HomeColors.avatarBackground,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: HomeColors.burgundy.withValues(alpha: 0.1),
                    width: 2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: profile.avatarUrl.trim().isNotEmpty
                    ? Image.network(
                        profile.avatarUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => _avatarFallback(),
                      )
                    : _avatarFallback(),
              ),
              if (profile.isOnline)
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D32),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                  ),
                ),
            ],
          ),
          if (isPro) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    HomeColors.gold.withValues(alpha: 0.95),
                    HomeColors.gold.withValues(alpha: 0.75),
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Pro',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  profile.fullName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              if (profile.isVerified) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.verified_rounded,
                  color: Colors.blue.shade600,
                  size: 20,
                ),
              ],
            ],
          ),
          if (profile.specializationsLabel.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              profile.specializationsLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: HomeColors.subtitleText,
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.star_rounded, size: 16, color: HomeColors.gold),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  ratingText,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.titleText,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: HomeColors.burgundy.withValues(alpha: 0.12),
              ),
              Icon(
                Icons.shield_outlined,
                size: 15,
                color: HomeColors.mutedText.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 4),
              Text(
                '${profile.experience} yillik tajriba',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.titleText,
                ),
              ),
            ],
          ),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: HomeColors.mutedText,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    location,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: HomeColors.mutedText,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: profile.isOnline
                      ? const Color(0xFF2E7D32)
                      : HomeColors.mutedText,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                profile.isOnline ? 'Onlayn' : 'Offline',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: profile.isOnline
                      ? const Color(0xFF2E7D32)
                      : HomeColors.mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback() {
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: HomeColors.burgundy,
        ),
      ),
    );
  }

  static String _locationLabel(LawyerProfile profile) {
    if (profile.region.isEmpty && profile.district.isEmpty) return '';
    if (profile.district.isEmpty) return profile.region;
    if (profile.region.isEmpty) return profile.district;
    return '${profile.region}, ${profile.district}';
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.profile});

  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final freeConsult = _freeConsultLabel(profile.services.chat);
    final satisfaction = profile.rating > 0
        ? '${(profile.rating / 5 * 100).round()}%'
        : '—';
    final activityYear = profile.licenseIssueDate?.year;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: [
        _StatCard(
          icon: Icons.work_outline_rounded,
          value: profile.completedCases > 0
              ? '${profile.completedCases}'
              : '—',
          label: 'Muvaffaqiyatli ishlar',
        ),
        _StatCard(
          icon: Icons.access_time_rounded,
          value: freeConsult ?? '—',
          label: 'Bepul maslahat',
        ),
        _StatCard(
          icon: Icons.verified_user_outlined,
          value: satisfaction,
          label: 'Mijozlar qoniqishi',
        ),
        _StatCard(
          icon: Icons.calendar_today_outlined,
          value: activityYear != null ? '$activityYear' : '—',
          label: 'Faoliyat boshlangan',
        ),
      ],
    );
  }

  static String? _freeConsultLabel(LawyerServiceItem chat) {
    if (!chat.enabled) return null;
    if (chat.firstConsultationFree || chat.freeMinutes > 0) {
      final minutes = chat.freeMinutes > 0 ? chat.freeMinutes : 15;
      return '$minutes daqiqa';
    }
    return null;
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: HomeColors.burgundy),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: HomeColors.titleText,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: HomeColors.mutedText,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.profile});

  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Haqqimda',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: HomeColors.cardSurface,
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (profile.about.isNotEmpty) ...[
                Text(
                  profile.about,
                  style: const TextStyle(
                    fontSize: 14,
                    color: HomeColors.subtitleText,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 16),
                Divider(color: HomeColors.burgundy.withValues(alpha: 0.08)),
                const SizedBox(height: 12),
              ],
              _DetailRow(
                icon: Icons.work_outline_rounded,
                label: 'Mutaxassislik',
                value: profile.specializationsLabel.isNotEmpty
                    ? profile.specializationsLabel
                    : 'Ko\'rsatilmagan',
                valueColor: HomeColors.burgundy,
              ),
              _DetailRow(
                icon: Icons.school_outlined,
                label: 'Ta\'lim',
                value: 'Ma\'lumot kiritilmagan',
              ),
              _DetailRow(
                icon: Icons.language_outlined,
                label: 'Til bilish',
                value: profile.languages.isNotEmpty
                    ? profile.languages.join(', ')
                    : 'Ko\'rsatilmagan',
              ),
              _DetailRow(
                icon: Icons.location_on_outlined,
                label: 'Faoliyat hududi',
                value: _serviceAreaLabel(profile),
              ),
              _DetailRow(
                icon: Icons.business_outlined,
                label: 'Ish shakli',
                value: _workFormatLabel(profile),
              ),
              _DetailRow(
                icon: Icons.shield_outlined,
                label: 'A\'zolik',
                value: _membershipLabel(profile),
              ),
              _DetailRow(
                icon: Icons.verified_outlined,
                label: 'Guvohnoma raqami',
                value: profile.licenseNumber.isNotEmpty
                    ? '№ ${profile.licenseNumber}'
                    : 'Ko\'rsatilmagan',
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _serviceAreaLabel(LawyerProfile profile) {
    if (profile.serviceArea.nationwide) return 'Butun O\'zbekiston';
    if (profile.serviceArea.regions.isNotEmpty) {
      return profile.serviceArea.regions.join(', ');
    }
    final parts = <String>[];
    if (profile.district.isNotEmpty) parts.add(profile.district);
    if (profile.region.isNotEmpty) parts.add('${profile.region} viloyati');
    return parts.isNotEmpty ? parts.join(' va ') : 'Ko\'rsatilmagan';
  }

  static String _workFormatLabel(LawyerProfile profile) {
    final parts = <String>[];
    if (profile.services.offline.enabled) parts.add('Ofisda');
    if (profile.serviceArea.online || profile.services.video.enabled) {
      parts.add('Onlayn');
    }
    return parts.isNotEmpty ? parts.join(', ') : 'Ko\'rsatilmagan';
  }

  static String _membershipLabel(LawyerProfile profile) {
    if (profile.lawFirmName.trim().isNotEmpty) {
      return profile.lawFirmName.trim();
    }
    if (profile.isVerified) {
      return 'O\'zbekiston Advokatlar palatasi a\'zosi';
    }
    return 'Ko\'rsatilmagan';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: HomeColors.mutedText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? HomeColors.titleText,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServicesSection extends StatelessWidget {
  const _ServicesSection({required this.profile});

  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final items = profile.serviceEntries.isNotEmpty
        ? _serviceItemsFromEntries(profile.serviceEntries)
        : _buildServiceItems(profile.services);
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Xizmat turlari va narxlari',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: HomeColors.cardSurface,
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: HomeColors.burgundy.withValues(alpha: 0.06),
                  ),
                _ServiceListTile(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ServiceDisplayItem {
  const _ServiceDisplayItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.priceLabel,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String description;
  final String priceLabel;
  final String subtitle;
}

class _ServiceListTile extends StatelessWidget {
  const _ServiceListTile({required this.item});

  final _ServiceDisplayItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: HomeColors.burgundy.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(item.icon, size: 20, color: HomeColors.burgundy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: HomeColors.titleText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HomeColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.priceLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: HomeColors.burgundy,
                ),
              ),
              if (item.subtitle.isNotEmpty)
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: HomeColors.mutedText,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: HomeColors.mutedText.withValues(alpha: 0.6),
          ),
        ],
      ),
    );
  }
}

List<_ServiceDisplayItem> _serviceItemsFromEntries(
  List<LawyerServiceEntry> entries,
) {
  IconData iconFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('video')) return Icons.videocam_outlined;
    if (t.contains('ofis') || t.contains('qabul')) {
      return Icons.person_outline_rounded;
    }
    if (t.contains('hujjat')) return Icons.description_outlined;
    if (t.contains('sud') || t.contains('vakil')) return Icons.gavel_outlined;
    if (t.contains('media')) return Icons.handshake_outlined;
    if (t.contains('telefon')) return Icons.phone_outlined;
    return Icons.chat_bubble_outline_rounded;
  }

  return entries
      .where((e) => e.enabled)
      .map(
        (e) => _ServiceDisplayItem(
          icon: iconFor(e.title),
          title: e.title,
          description: e.description,
          priceLabel: e.priceLabel,
          subtitle: e.duration,
        ),
      )
      .toList();
}

List<_ServiceDisplayItem> _buildServiceItems(LawyerServices services) {
  final items = <_ServiceDisplayItem>[];

  void addIfEnabled({
    required LawyerServiceItem item,
    required IconData icon,
    required String title,
    required String description,
    String billingFallback = 'soat',
  }) {
    if (!item.enabled) return;
    items.add(
      _ServiceDisplayItem(
        icon: icon,
        title: title,
        description: description,
        priceLabel: _formatServicePrice(item),
        subtitle: item.billingMethod.isNotEmpty
            ? item.billingMethod.toLowerCase()
            : billingFallback,
      ),
    );
  }

  final chat = services.chat;
  if (chat.enabled) {
    if (chat.firstConsultationFree || chat.freeMinutes > 0) {
      final minutes = chat.freeMinutes > 0 ? chat.freeMinutes : 15;
      items.add(
        _ServiceDisplayItem(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Huquqiy maslahat',
          description: 'Birinchi maslahat bepul',
          priceLabel: '$minutes daqiqa',
          subtitle: 'bepul',
        ),
      );
    } else if (chat.price > 0) {
      addIfEnabled(
        item: chat,
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Huquqiy maslahat',
        description: 'Onlayn maslahat',
      );
    }
  }

  addIfEnabled(
    item: services.documents,
    icon: Icons.description_outlined,
    title: 'Hujjat tayyorlash',
    description: 'Shartnoma va arizalar',
    billingFallback: 'ish yakunigacha',
  );
  addIfEnabled(
    item: services.court,
    icon: Icons.gavel_outlined,
    title: 'Sudda vakillik qilish',
    description: 'Sud jarayonlarida himoya',
    billingFallback: 'ish yakunigacha',
  );
  addIfEnabled(
    item: services.video,
    icon: Icons.videocam_outlined,
    title: 'Video maslahat',
    description: 'Onlayn videomuloqot',
  );
  addIfEnabled(
    item: services.offline,
    icon: Icons.person_outline_rounded,
    title: 'Ofisda qabul',
    description: 'Shaxsan uchrashuv',
  );
  addIfEnabled(
    item: services.phone,
    icon: Icons.phone_outlined,
    title: 'Telefon maslahat',
    description: 'Telefon orqali maslahat',
  );

  return items;
}

String _formatServicePrice(LawyerServiceItem item) {
  if (item.firstConsultationFree && item.price <= 0) {
    final minutes = item.freeMinutes > 0 ? item.freeMinutes : 15;
    return '$minutes daqiqa';
  }
  if (item.price <= 0) return 'Kelishiladi';
  return '${_formatPrice(item.price)}/soat';
}

String _formatPrice(double price) {
  final digits = price.toStringAsFixed(0);
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final position = digits.length - i;
    buffer.write(digits[i]);
    if (position > 1 && position % 3 == 1) buffer.write(',');
  }
  return "${buffer.toString()} so'm";
}

class _AchievementsSection extends StatelessWidget {
  const _AchievementsSection({required this.profile});

  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final happyClients = profile.reviewCount > 0
        ? '${profile.reviewCount}+'
        : (profile.profileViews > 0 ? '${profile.profileViews}+' : '—');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tajriba va yutuqlar',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: HomeColors.titleText,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 88,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _AchievementCard(
                icon: Icons.emoji_events_outlined,
                value: profile.experience > 0 ? '${profile.experience}+ yil' : '—',
                label: 'Ish tajribasi',
              ),
              const SizedBox(width: 10),
              _AchievementCard(
                icon: Icons.folder_outlined,
                value: profile.completedCases > 0
                    ? '${profile.completedCases}+'
                    : '—',
                label: 'Muvaffaqiyatli ishlar',
              ),
              const SizedBox(width: 10),
              _AchievementCard(
                icon: Icons.people_outline_rounded,
                value: happyClients,
                label: 'Mamnun mijozlar',
              ),
              const SizedBox(width: 10),
              _AchievementCard(
                icon: Icons.star_outline_rounded,
                value: profile.rating > 0
                    ? '${profile.rating.toStringAsFixed(1)}/5'
                    : '—',
                label: 'O\'rtacha reyting',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: HomeColors.burgundy),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: HomeColors.titleText,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: HomeColors.mutedText),
          ),
        ],
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        HomeLayout.screenPadding,
        12,
        HomeLayout.screenPadding,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      decoration: BoxDecoration(
        color: HomeColors.cardSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: HomeColors.burgundy,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Advokatga ish topshirish',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Forma to\'ldirib, ish topshirasiz va kabinetingizda davom ettirasiz',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: HomeColors.mutedText,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(HomeLayout.screenPadding),
      child: Column(
        children: [
          Container(
            height: 280,
            decoration: BoxDecoration(
              color: HomeColors.cardSurface,
              borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(
              2,
              (_) => Expanded(
                child: Container(
                  height: 90,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: HomeColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(
              2,
              (_) => Expanded(
                child: Container(
                  height: 90,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: HomeColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
