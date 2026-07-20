import 'package:flutter/material.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/home_layout.dart';
import 'package:shaxsiy_advokat_v2/features/ai_assistant/presentation/constants/ai_chat_constants.dart';

class AiWelcomeSection extends StatelessWidget {
  const AiWelcomeSection({
    super.key,
    required this.onQuickAction,
  });

  final ValueChanged<String> onQuickAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HomeLayout.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: HomeColors.cardSurface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SelectableText(
              AiChatConstants.welcomeMessage,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: HomeColors.titleText,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AiChatConstants.quickActions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final action = AiChatConstants.quickActions[index];
                return ActionChip(
                  label: Text(action.label),
                  onPressed: () => onQuickAction(action.message),
                  backgroundColor: HomeColors.burgundy.withValues(alpha: 0.08),
                  labelStyle: const TextStyle(
                    color: HomeColors.burgundy,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: HomeColors.burgundy.withValues(alpha: 0.15),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
