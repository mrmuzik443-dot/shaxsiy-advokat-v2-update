import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyer_filters.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyers_search_extras.dart';

class LawyersFilterChipsRow extends StatelessWidget {
  const LawyersFilterChipsRow({
    super.key,
    required this.filters,
    required this.extras,
    required this.onFiltersChanged,
    required this.onExtrasChanged,
  });

  final LawyerFilters filters;
  final LawyersSearchExtras extras;
  final ValueChanged<LawyerFilters> onFiltersChanged;
  final ValueChanged<LawyersSearchExtras> onExtrasChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FilterChipButton(
            icon: Icons.location_on_outlined,
            label: 'Hudud',
            value: filters.region == LawyerFilterOptions.allRegions
                ? 'Barchasi'
                : filters.region,
            onTap: () => _pickRegion(context),
          ),
          const SizedBox(width: 8),
          _FilterChipButton(
            icon: Icons.work_outline_rounded,
            label: 'Mutaxassislik',
            value: filters.specializations.isEmpty
                ? 'Barchasi'
                : filters.specializations.first,
            onTap: () => _pickSpecialization(context),
          ),
          const SizedBox(width: 8),
          _FilterChipButton(
            icon: Icons.card_giftcard_outlined,
            label: 'Bepul maslahat',
            value: extras.requireFreeConsultation ? 'Bepul' : 'Barchasi',
            onTap: () => _pickFreeConsultation(context),
          ),
          const SizedBox(width: 8),
          _FilterChipButton(
            icon: Icons.shield_outlined,
            label: 'Tajriba (yil)',
            value: _experienceLabel(),
            onTap: () => _pickExperience(context),
          ),
        ],
      ),
    );
  }

  String _experienceLabel() {
    if (extras.requireExperienceOnePlus && filters.experienceStepIndex == 0) {
      return '1+ yil';
    }
    if (filters.experienceStepIndex <= 0) return 'Barchasi';
    final value =
        LawyerFilterOptions.experienceSteps[filters.experienceStepIndex];
    return value >= 20 ? '20+ yil' : '$value+ yil';
  }

  Future<void> _pickRegion(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: HomeColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _OptionsSheet(
        title: 'Hudud',
        options: LawyerFilterOptions.regions,
        selected: filters.region,
      ),
    );
    if (selected != null) {
      onFiltersChanged(filters.copyWith(region: selected));
    }
  }

  Future<void> _pickSpecialization(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: HomeColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _OptionsSheet(
        title: 'Mutaxassislik',
        options: LawyerFilterOptions.specializations,
        selected: filters.specializations.isEmpty
            ? LawyerFilterOptions.allSpecializations
            : filters.specializations.first,
      ),
    );
    if (selected == null) return;
    if (selected == LawyerFilterOptions.allSpecializations) {
      onFiltersChanged(filters.copyWith(specializations: {}));
    } else {
      onFiltersChanged(filters.copyWith(specializations: {selected}));
    }
  }

  Future<void> _pickFreeConsultation(BuildContext context) async {
    final selected = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: HomeColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _BoolOptionsSheet(
        title: 'Bepul maslahat',
        options: const [
          (label: 'Barchasi', value: false),
          (label: 'Faqat bepul maslahat', value: true),
        ],
        selected: extras.requireFreeConsultation,
      ),
    );
    if (selected != null) {
      onExtrasChanged(
        extras.copyWith(requireFreeConsultation: selected),
      );
    }
  }

  Future<void> _pickExperience(BuildContext context) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: HomeColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ExperienceSheet(
        selectedIndex: extras.requireExperienceOnePlus &&
                filters.experienceStepIndex == 0
            ? 1
            : filters.experienceStepIndex,
        onePlus: extras.requireExperienceOnePlus,
      ),
    );
    if (selected == null) return;
    switch (selected) {
      case 0:
        onFiltersChanged(filters.copyWith(experienceStepIndex: 0));
        onExtrasChanged(extras.copyWith(requireExperienceOnePlus: false));
      case 1:
        onFiltersChanged(filters.copyWith(experienceStepIndex: 0));
        onExtrasChanged(extras.copyWith(requireExperienceOnePlus: true));
      case 2:
        onFiltersChanged(filters.copyWith(experienceStepIndex: 1));
        onExtrasChanged(extras.copyWith(requireExperienceOnePlus: false));
      case 3:
        onFiltersChanged(filters.copyWith(experienceStepIndex: 2));
        onExtrasChanged(extras.copyWith(requireExperienceOnePlus: false));
    }
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeColors.cardSurface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: HomeColors.burgundy.withValues(alpha: 0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: HomeColors.mutedText),
              const SizedBox(width: 6),
              Text(
                '$label / $value',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.titleText,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: HomeColors.mutedText.withValues(alpha: 0.9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionsSheet extends StatelessWidget {
  const _OptionsSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<String> options;
  final String selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: HomeColors.titleText,
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final option = options[index];
                final isSelected = option == selected;
                return ListTile(
                  title: Text(option),
                  trailing: isSelected
                      ? const Icon(Icons.check_rounded, color: HomeColors.burgundy)
                      : null,
                  onTap: () => Navigator.pop(context, option),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BoolOptionsSheet extends StatelessWidget {
  const _BoolOptionsSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<({String label, bool value})> options;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: HomeColors.titleText,
              ),
            ),
          ),
          ...options.map(
            (option) => ListTile(
              title: Text(option.label),
              trailing: option.value == selected
                  ? const Icon(Icons.check_rounded, color: HomeColors.burgundy)
                  : null,
              onTap: () => Navigator.pop(context, option.value),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExperienceSheet extends StatelessWidget {
  const _ExperienceSheet({
    required this.selectedIndex,
    required this.onePlus,
  });

  final int selectedIndex;
  final bool onePlus;

  @override
  Widget build(BuildContext context) {
    final labels = ['Barchasi', '1+ yil', '5+ yil', '10+ yil'];
    final effectiveSelected =
        onePlus && selectedIndex == 0 ? 1 : selectedIndex.clamp(0, 3);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Tajriba (yil)',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: HomeColors.titleText,
              ),
            ),
          ),
          ...List.generate(labels.length, (index) {
            return ListTile(
              title: Text(labels[index]),
              trailing: index == effectiveSelected
                  ? const Icon(Icons.check_rounded, color: HomeColors.burgundy)
                  : null,
              onTap: () => Navigator.pop(context, index),
            );
          }),
        ],
      ),
    );
  }
}
