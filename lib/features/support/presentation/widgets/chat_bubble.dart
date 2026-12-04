import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/data/models/support_message_model.dart';

class ChatBubble extends StatelessWidget {
  final SupportMessageModel message;
  final ValueChanged<bool>? onFeedback;

  const ChatBubble({
    super.key,
    required this.message,
    this.onFeedback,
  });

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return _buildSystemMessage();
    }

    final isUser = message.isFromUser;
    final timeStr = DateFormat('hh:mm a').format(message.createdAt);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            _buildAvatar(),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isUser)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          message.isFromAi ? 'Nexa AI' : 'Support Specialist',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: message.isFromAi
                                ? AppColors.primary
                                : AppColors.secondary,
                          ),
                        ),
                        if (message.isFromAi) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Groq Llama 3.3',
                              style: TextStyle(
                                fontSize: 9,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14.0, vertical: 10.0),
                  decoration: BoxDecoration(
                    gradient: isUser ? AppColors.primaryGradient : null,
                    color: isUser
                        ? null
                        : (message.isFromAgent
                            ? const Color(0xFFF0FDF4)
                            : AppColors.grey100),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border: message.isFromAgent
                        ? Border.all(
                            color: AppColors.secondary.withValues(alpha: 0.3))
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.text,
                        style: TextStyle(
                          color: isUser ? Colors.white : AppColors.grey900,
                          fontSize: 14.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 10,
                              color: isUser
                                  ? Colors.white.withValues(alpha: 0.7)
                                  : AppColors.grey500,
                            ),
                          ),
                          if (isUser) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.done_all,
                              size: 13,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Feedback for AI answers
                if (message.isFromAi && onFeedback != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, left: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => onFeedback!(true),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Icon(
                              message.feedbackUp == true
                                  ? Icons.thumb_up
                                  : Icons.thumb_up_alt_outlined,
                              size: 14,
                              color: message.feedbackUp == true
                                  ? AppColors.primary
                                  : AppColors.grey500,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => onFeedback!(false),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Icon(
                              message.feedbackUp == false
                                  ? Icons.thumb_down
                                  : Icons.thumb_down_alt_outlined,
                              size: 14,
                              color: message.feedbackUp == false
                                  ? AppColors.error
                                  : AppColors.grey500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (message.isFromAi) {
      return Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.auto_awesome,
          size: 16,
          color: Colors.white,
        ),
      );
    }
    return Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: AppColors.secondaryLight,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.support_agent,
        size: 18,
        color: AppColors.white,
      ),
    );
  }

  Widget _buildSystemMessage() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.grey200.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Text(
          message.text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.grey700,
            height: 1.3,
          ),
        ),
      ),
    );
  }
}
