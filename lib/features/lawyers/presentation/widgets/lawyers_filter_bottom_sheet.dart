import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/constants/lawyer_filter_options.dart';
import 'package:shaxsiy_advokat_v2/features/lawyers/presentation/models/lawyer_filters.dart';

class LawyersFilterBottomSheet extends StatefulWidget {
  const LawyersFilterBottomSheet({
    super.key,
    required this.initialFilters,
  });

  final LawyerFilters initialFilters;

  static Future<LawyerFilters?> show(
    BuildContext context, {
    required LawyerFilters initialFilters,
  }) {
    return showModalBottomSheet<LawyerFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (_) => LawyersFilterBottomSheet(initialFilters: initialFilters),
    );
  }

  @override
  State<LawyersFilterBottomSheet> createState() =>
      _LawyersFilterBottomSheetState();
}

class _LawyersFilterBottomSheetState extends State<LawyersFilterBottomSheet> {
  late LawyerFilters _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilters;
  }

  void _resetDraft() {
    setState(() => _draft = LawyerFilters.defaults);
  }

  void _apply() {
    Navigator.of(context).pop(_draft);
  }

  String _experienceLabel(int stepIndex) {
    final value = LawyerFilterOptions.experienceSteps[stepIndex];
    return value >= 20 ? '20+ yil' : '$value yil';
  }

  String _formatPriceLabel(double value) {
    if (value >= LawyerFilterOptions.priceMax) return '1 000 000+';
    final digits = value.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final position = digits.length - i;
      buffer.write(digits[i]);
      if (position > 1 && position % 3 == 1) buffer.write(' ');
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: HomeColors.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: HomeColors.mutedText.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Filtrlash',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: HomeColors.titleText,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle('Viloyat'),
                      const SizedBox(height: 8),
                      ...LawyerFilterOptions.regions.map((region) {
                        final selected = _draft.region == region;
                        return InkWell(
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(region: region),
                          ),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  size: 20,
                                  color: selected
                                      ? HomeColors.burgundy
                                      : HomeColors.mutedText,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    region,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: selected
                                          ? HomeColors.titleText
                                          : HomeColors.subtitleText,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      _SectionTitle('Mutaxassislik'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: LawyerFilterOptions.specializations
                            .where((s) => s != LawyerFilterOptions.allSpecializations)
                            .map((label) {
                          final selected = _draft.specializations.contains(label);
                          return FilterChip(
                            label: Text(label),
                            selected: selected,
                            onSelected: (isSelected) {
                              setState(() {
                                final next = Set<String>.from(_draft.specializations);
                                if (isSelected) {
                                  next.add(label);
                                } else {
                                  next.remove(label);
                                }
                                _draft = _draft.copyWith(specializations: next);
                              });
                            },
                            selectedColor: HomeColors.burgundy.withValues(alpha: 0.15),
                            checkmarkColor: HomeColors.burgundy,
                            labelStyle: TextStyle(
                              color: selected ? HomeColors.burgundy : HomeColors.titleText,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? HomeColors.burgundy
                                  : HomeColors.burgundy.withValues(alpha: 0.15),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle('Minimal tajriba'),
                      const SizedBox(height: 4),
                      Slider(
                        value: _draft.experienceStepIndex.toDouble(),
                        min: 0,
                        max: (LawyerFilterOptions.experienceSteps.length - 1).toDouble(),
                        divisions: LawyerFilterOptions.experienceSteps.length - 1,
                        activeColor: HomeColors.burgundy,
                        label: _experienceLabel(_draft.experienceStepIndex),
                        onChanged: (value) {
                          setState(
                            () => _draft = _draft.copyWith(
                              experienceStepIndex: value.round(),
                            ),
                          );
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: LawyerFilterOptions.experienceSteps
                            .map(
                              (years) => Text(
                                years >= 20 ? '20+ yil' : '$years yil',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: HomeColors.mutedText,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle('Narx oralig\'i'),
                      const SizedBox(height: 4),
                      RangeSlider(
                        values: RangeValues(_draft.minPrice, _draft.maxPrice),
                        min: LawyerFilterOptions.priceMin,
                        max: LawyerFilterOptions.priceMax,
                        divisions: 4,
                        activeColor: HomeColors.burgundy,
                        labels: RangeLabels(
                          _formatPriceLabel(_draft.minPrice),
                          _formatPriceLabel(_draft.maxPrice),
                        ),
                        onChanged: (values) {
                          setState(
                            () => _draft = _draft.copyWith(
                              minPrice: values.start,
                              maxPrice: values.end,
                            ),
                          );
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: LawyerFilterOptions.priceLabels
                            .map(
                              (label) => Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: HomeColors.mutedText,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _draft.verifiedOnly,
                        onChanged: null,
                        activeThumbColor: HomeColors.burgundy,
                        title: const Text(
                          'Faqat tasdiqlangan advokatlar',
                          style: TextStyle(
                            fontSize: 14,
                            color: HomeColors.titleText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resetDraft,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: HomeColors.burgundy,
                          side: const BorderSide(color: HomeColors.burgundy),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Tozalash',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _apply,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: HomeColors.burgundy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Qo\'llash',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: HomeColors.titleText,
      ),
    );
  }
}
