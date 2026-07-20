import 'package:flutter/material.dart';

import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';

import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';



class LawyerHeroCard extends StatelessWidget {

  const LawyerHeroCard({

    super.key,

    required this.lawyerName,

    this.isLoading = false,

    this.isLimitedMode = false,

    this.completionPercent = 0,

    this.statusLabel = 'Tekshiruv kutilmoqda',

  });



  final String lawyerName;

  final bool isLoading;

  final bool isLimitedMode;

  final int completionPercent;

  final String statusLabel;



  String get _displayName {

    final trimmed = lawyerName.trim();

    if (trimmed.isEmpty) return trimmed;

    return trimmed[0].toUpperCase() + trimmed.substring(1);

  }



  @override

  Widget build(BuildContext context) {

    return Container(

      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),

      decoration: BoxDecoration(

        color: HomeColors.burgundy,

        borderRadius: BorderRadius.circular(HomeLayout.aiCardRadius),

        boxShadow: [

          BoxShadow(

            color: HomeColors.burgundy.withValues(alpha: 0.22),

            blurRadius: 12,

            offset: const Offset(0, 6),

          ),

        ],

      ),

      child: isLimitedMode ? _buildLimitedContent() : _buildFullContent(),

    );

  }



  Widget _buildLimitedContent() {

    return Column(

      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        Row(

          children: [

            Container(

              width: 56,

              height: 56,

              decoration: BoxDecoration(

                color: Colors.white.withValues(alpha: 0.15),

                shape: BoxShape.circle,

                border: Border.all(

                  color: HomeColors.gold.withValues(alpha: 0.6),

                  width: 2,

                ),

              ),

              child: const Icon(

                Icons.person_rounded,

                color: Colors.white,

                size: 28,

              ),

            ),

            const SizedBox(width: 14),

            Expanded(

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  if (isLoading)

                    const SizedBox(

                      height: 22,

                      width: 22,

                      child: CircularProgressIndicator(

                        strokeWidth: 2,

                        color: Colors.white,

                      ),

                    )

                  else

                    Text(

                      _displayName.isEmpty ? 'Advokat' : _displayName,

                      style: const TextStyle(

                        color: Colors.white,

                        fontSize: 18,

                        fontWeight: FontWeight.bold,

                        height: 1.2,

                      ),

                    ),

                  const SizedBox(height: 4),

                  const Text(

                    'Advokat',

                    style: TextStyle(

                      color: HomeColors.gold,

                      fontSize: 13,

                      fontWeight: FontWeight.w600,

                    ),

                  ),

                ],

              ),

            ),

            Container(

              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),

              decoration: BoxDecoration(

                color: Colors.white.withValues(alpha: 0.12),

                borderRadius: BorderRadius.circular(999),

              ),

              child: const Icon(

                Icons.hourglass_top_rounded,

                color: HomeColors.gold,

                size: 18,

              ),

            ),

          ],

        ),

        const SizedBox(height: 16),

        Text(

          'Profil tayyor emas',

          style: TextStyle(

            color: Colors.white.withValues(alpha: 0.92),

            fontSize: 14,

            fontWeight: FontWeight.w600,

          ),

        ),

        const SizedBox(height: 6),

        Row(

          children: [

            const Text(

              'Status:',

              style: TextStyle(

                color: HomeColors.gold,

                fontSize: 12,

                fontWeight: FontWeight.w600,

              ),

            ),

            const SizedBox(width: 6),

            Expanded(

              child: Text(

                statusLabel,

                style: TextStyle(

                  color: Colors.white.withValues(alpha: 0.88),

                  fontSize: 12,

                  fontWeight: FontWeight.w500,

                ),

              ),

            ),

          ],

        ),

        const SizedBox(height: 12),

        Row(

          children: [

            Expanded(

              child: ClipRRect(

                borderRadius: BorderRadius.circular(999),

                child: LinearProgressIndicator(

                  value: completionPercent / 100,

                  minHeight: 8,

                  backgroundColor: Colors.white.withValues(alpha: 0.14),

                  color: HomeColors.gold,

                ),

              ),

            ),

            const SizedBox(width: 10),

            Text(

              '$completionPercent%',

              style: const TextStyle(

                color: Colors.white,

                fontSize: 13,

                fontWeight: FontWeight.bold,

              ),

            ),

          ],

        ),

      ],

    );

  }



  Widget _buildFullContent() {

    return Row(

      children: [

        Container(

          width: 56,

          height: 56,

          decoration: BoxDecoration(

            color: Colors.white.withValues(alpha: 0.15),

            shape: BoxShape.circle,

            border: Border.all(

              color: HomeColors.gold.withValues(alpha: 0.6),

              width: 2,

            ),

          ),

          child: const Icon(

            Icons.person_rounded,

            color: Colors.white,

            size: 28,

          ),

        ),

        const SizedBox(width: 14),

        Expanded(

          child: Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              if (isLoading)

                const SizedBox(

                  height: 22,

                  width: 22,

                  child: CircularProgressIndicator(

                    strokeWidth: 2,

                    color: Colors.white,

                  ),

                )

              else

                Text(

                  _displayName,

                  style: const TextStyle(

                    color: Colors.white,

                    fontSize: 18,

                    fontWeight: FontWeight.bold,

                    height: 1.2,

                  ),

                ),

              const SizedBox(height: 4),

              const Text(

                'Advokat',

                style: TextStyle(

                  color: HomeColors.gold,

                  fontSize: 13,

                  fontWeight: FontWeight.w600,

                ),

              ),

              const SizedBox(height: 8),

              Row(

                children: [

                  const Icon(

                    Icons.star_rounded,

                    color: HomeColors.gold,

                    size: 16,

                  ),

                  const SizedBox(width: 4),

                  Text(

                    '—',

                    style: TextStyle(

                      color: Colors.white.withValues(alpha: 0.85),

                      fontSize: 13,

                      fontWeight: FontWeight.w500,

                    ),

                  ),

                  const SizedBox(width: 4),

                  Text(

                    '(0)',

                    style: TextStyle(

                      color: Colors.white.withValues(alpha: 0.65),

                      fontSize: 12,

                    ),

                  ),

                ],

              ),

            ],

          ),

        ),

        Container(

          width: 40,

          height: 40,

          decoration: const BoxDecoration(

            color: HomeColors.gold,

            shape: BoxShape.circle,

          ),

          child: const Icon(

            Icons.verified_rounded,

            color: Colors.white,

            size: 22,

          ),

        ),

      ],

    );

  }

}


