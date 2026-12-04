import 'package:flutter/material.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/data/models/support_chat_model.dart';

class EscalationBanner extends StatelessWidget {
  final SupportChatModel chat;
  final VoidCallback onEscalate;
  final VoidCallback onClose;

  const EscalationBanner({
    super.key,
    required this.chat,
    required this.onEscalate,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    if (chat.isClosed) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: AppColors.grey200,
        child: const Row(
          children: [
            Icon(Icons.check_circle, size: 16, color: AppColors.secondary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'This support session is closed.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    if (chat.isEscalated) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          border: Border(
            bottom: BorderSide(color: AppColors.warning.withValues(alpha: 0.3)),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.support_agent,
                size: 18,
                color: AppColors.warningDark,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assigned to Human Agent',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.warningDark,
                    ),
                  ),
                  Text(
                    'A specialist will join shortly. All messages are live.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onClose,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppColors.grey700,
              ),
              child: const Text('End Chat', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
      );
    }

    // Default: AI Active banner with option to talk to human
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.grey50,
        border: Border(
          bottom: BorderSide(color: AppColors.grey200),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome,
              size: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Nexa AI is handling this chat 24/7',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.grey700,
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: onEscalate,
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            icon: const Icon(Icons.headset_mic, size: 14, color: AppColors.primary),
            label: const Text(
              'Talk to Agent',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
