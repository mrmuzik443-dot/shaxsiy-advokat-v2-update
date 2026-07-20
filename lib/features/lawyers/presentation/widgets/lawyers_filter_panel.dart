import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyer_filters.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyers_search_extras.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/utils/lawyers_search_helpers.dart';

class LawyersFilterPanel extends StatelessWidget {
  const LawyersFilterPanel({
    super.key,
    required this.expanded,
    required this.draftFilters,
    required this.draftExtras,
    required this.onFiltersChanged,
    required this.onExtrasChanged,
    required this.onClear,
    required this.onApply,
  });

  final bool expanded;
  final LawyerFilters draftFilters;
  final LawyersSearchExtras draftExtras;
  final ValueChanged<LawyerFilters> onFiltersChanged;
  final ValueChanged<LawyersSearchExtras> onExtrasChanged;
  final VoidCallback onClear;
  final VoidCallback onApply;

  int get _selectedExperienceChip {
    if (draftExtras.requireExperienceOnePlus &&
        draftFilters.experienceStepIndex == 0) {
      return 1;
    }
    switch (draftFilters.experienceStepIndex) {
      case 0:
        return 0;
      case 1:
        return 2;
      case 2:
        return 3;
      default:
        return draftFilters.experienceStepIndex >= 3 ? 3 : 0;
    }
  }

  void _selectExperienceChip(int index) {
    switch (index) {
      case 0:
        onFiltersChanged(
          draftFilters.copyWith(experienceStepIndex: 0),
        );
        onExtrasChanged(
          draftExtras.copyWith(requireExperienceOnePlus: false),
        );
      case 1:
        onFiltersChanged(
          draftFilters.copyWith(experienceStepIndex: 0),
        );
        onExtrasChanged(
          draftExtras.copyWith(requireExperienceOnePlus: true),
        );
      case 2:
        onFiltersChanged(
          draftFilters.copyWith(experienceStepIndex: 1),
        );
        onExtrasChanged(
          draftExtras.copyWith(requireExperienceOnePlus: false),
        );
      case 3:
        onFiltersChanged(
          draftFilters.copyWith(experienceStepIndex: 2),
        );
        onExtrasChanged(
          draftExtras.copyWith(requireExperienceOnePlus: false),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: !expanded
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Material(
                color: HomeColors.cardSurface,
                elevation: 0,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: HomeColors.burgundy.withValues(alpha: 0.1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * 0.52,
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            child: _FilterPanelBody(
                              draftFilters: draftFilters,
                              draftExtras: draftExtras,
                              selectedExperienceChip: _selectedExperienceChip,
                              onFiltersChanged: onFiltersChanged,
                              onExtrasChanged: onExtrasChanged,
                              onExperienceChipSelected: _selectExperienceChip,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          decoration: BoxDecoration(
                            color: HomeColors.background.withValues(alpha: 0.6),
                            border: Border(
                              top: BorderSide(
                                color: HomeColors.burgundy.withValues(alpha: 0.08),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              TextButton(
                                onPressed: onClear,
                                child: const Text(
                                  'Tozalash',
                                  style: TextStyle(
                                    color: HomeColors.burgundy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              FilledButton(
                                onPressed: onApply,
                                style: FilledButton.styleFrom(
                                  backgroundColor: HomeColors.burgundy,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'Advokatlarni ko\'rsatish',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _FilterPanelBody extends StatelessWidget {
  const _FilterPanelBody({
    required this.draftFilters,
    required this.draftExtras,
    required this.selectedExperienceChip,
    required this.onFiltersChanged,
    required this.onExtrasChanged,
    required this.onExperienceChipSelected,
  });

  final LawyerFilters draftFilters;
  final LawyersSearchExtras draftExtras;
  final int selectedExperienceChip;
  final ValueChanged<LawyerFilters> onFiltersChanged;
  final ValueChanged<LawyersSearchExtras> onExtrasChanged;
  final ValueChanged<int> onExperienceChipSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(title: 'HUDUD'),
        const SizedBox(height: 8),
        _RegionDropdown(
          value: draftFilters.region,
          onChanged: (value) {
            if (value == null) return;
            onFiltersChanged(draftFilters.copyWith(region: value));
          },
        ),
        const SizedBox(height: 18),
        const _SectionHeader(title: 'NARX'),
        const SizedBox(height: 8),
        RangeSlider(
          values: RangeValues(draftFilters.minPrice, draftFilters.maxPrice),
          min: LawyerFilterOptions.priceMin,
          max: LawyerFilterOptions.priceMax,
          divisions: 20,
          activeColor: HomeColors.burgundy,
          labels: RangeLabels(
            LawyersSearchHelpers.formatPrice(draftFilters.minPrice),
            LawyersSearchHelpers.formatPrice(draftFilters.maxPrice),
          ),
          onChanged: (values) {
            onFiltersChanged(
              draftFilters.copyWith(
                minPrice: values.start,
                maxPrice: values.end,
              ),
            );
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LawyersSearchHelpers.formatPrice(draftFilters.minPrice),
              style: const TextStyle(
                fontSize: 12,
                color: HomeColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              LawyersSearchHelpers.formatPrice(draftFilters.maxPrice),
              style: const TextStyle(
                fontSize: 12,
                color: HomeColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: LawyerFilterOptions.priceQuickRanges.map((range) {
            final selected = draftFilters.minPrice == range.min &&
                draftFilters.maxPrice == range.max;
            return ChoiceChip(
              label: Text(range.label),
              selected: selected,
              onSelected: (_) {
                onFiltersChanged(
                  draftFilters.copyWith(
                    minPrice: range.min,
                    maxPrice: range.max,
                  ),
                );
              },
              selectedColor: HomeColors.burgundy.withValues(alpha: 0.14),
              labelStyle: TextStyle(
                color: selected ? HomeColors.burgundy : HomeColors.titleText,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
              side: BorderSide(
                color: selected
                    ? HomeColors.burgundy
                    : HomeColors.burgundy.withValues(alpha: 0.12),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        const _SectionHeader(title: 'REYTING'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: LawyerFilterOptions.ratingOptions.map((option) {
            final selected = draftExtras.minRating == option.value;
            return ChoiceChip(
              label: Text(option.label),
              selected: selected,
              onSelected: (_) {
                onExtrasChanged(
                  draftExtras.copyWith(
                    minRating: option.value,
                    clearMinRating: option.value == null,
                  ),
                );
              },
              selectedColor: HomeColors.burgundy.withValues(alpha: 0.14),
              labelStyle: TextStyle(
                color: selected ? HomeColors.burgundy : HomeColors.titleText,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
              side: BorderSide(
                color: selected
                    ? HomeColors.burgundy
                    : HomeColors.burgundy.withValues(alpha: 0.12),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        const _SectionHeader(title: 'MUTAXASSISLIK'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: LawyerFilterOptions.specializations
              .where((item) => item != LawyerFilterOptions.allSpecializations)
              .map((label) {
            final selected = draftFilters.specializations.contains(label);
            return FilterChip(
              label: Text(label),
              selected: selected,
              onSelected: (isSelected) {
                final next = Set<String>.from(draftFilters.specializations);
                if (isSelected) {
                  next.add(label);
                } else {
                  next.remove(label);
                }
                onFiltersChanged(
                  draftFilters.copyWith(specializations: next),
                );
              },
              selectedColor: HomeColors.burgundy.withValues(alpha: 0.14),
              checkmarkColor: HomeColors.burgundy,
              labelStyle: TextStyle(
                color: selected ? HomeColors.burgundy : HomeColors.titleText,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
              side: BorderSide(
                color: selected
                    ? HomeColors.burgundy
                    : HomeColors.burgundy.withValues(alpha: 0.12),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        const _SectionHeader(title: 'FORMAT'),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: draftExtras.includeOnline,
          activeColor: HomeColors.burgundy,
          title: const Text('Online', style: TextStyle(fontSize: 14)),
          onChanged: (value) {
            onExtrasChanged(
              draftExtras.copyWith(includeOnline: value ?? true),
            );
          },
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: draftExtras.includeOffline,
          activeColor: HomeColors.burgundy,
          title: const Text('Offline', style: TextStyle(fontSize: 14)),
          onChanged: (value) {
            onExtrasChanged(
              draftExtras.copyWith(includeOffline: value ?? true),
            );
          },
        ),
        const SizedBox(height: 8),
        const _SectionHeader(title: 'TAJRIBA'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            LawyerFilterOptions.experienceChipLabels.length,
            (index) {
              final label = LawyerFilterOptions.experienceChipLabels[index];
              final selected = selectedExperienceChip == index;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => onExperienceChipSelected(index),
                selectedColor: HomeColors.burgundy.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  color: selected ? HomeColors.burgundy : HomeColors.titleText,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: selected
                      ? HomeColors.burgundy
                      : HomeColors.burgundy.withValues(alpha: 0.12),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: draftFilters.verifiedOnly,
          activeThumbColor: HomeColors.burgundy,
          title: const Text(
            'Faqat tasdiqlangan advokatlar',
            style: TextStyle(fontSize: 14),
          ),
          onChanged: (value) {
            onFiltersChanged(draftFilters.copyWith(verifiedOnly: value));
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: draftExtras.onlineNow,
          activeThumbColor: HomeColors.burgundy,
          title: const Text(
            'Hozir online',
            style: TextStyle(fontSize: 14),
          ),
          onChanged: (value) {
            onExtrasChanged(draftExtras.copyWith(onlineNow: value));
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: draftExtras.canRespondToday,
          activeThumbColor: HomeColors.burgundy,
          title: const Text(
            'Bugun javob bera oladi',
            style: TextStyle(fontSize: 14),
          ),
          onChanged: (value) {
            onExtrasChanged(
              draftExtras.copyWith(canRespondToday: value),
            );
          },
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: HomeColors.mutedText,
      ),
    );
  }
}

class _RegionDropdown extends StatelessWidget {
  const _RegionDropdown({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        filled: true,
        fillColor: HomeColors.background,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: HomeColors.burgundy.withValues(alpha: 0.12),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: HomeColors.burgundy.withValues(alpha: 0.12),
          ),
        ),
      ),
      items: LawyerFilterOptions.regions
          .map(
            (region) => DropdownMenuItem<String>(
              value: region,
              child: Text(region),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
