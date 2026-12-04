import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopnexa/core/config/app_env.dart';
import 'package:shopnexa/data/models/order_model.dart';
import 'package:shopnexa/data/models/support_message_model.dart';

final groqAiServiceProvider = Provider<GroqAiService>((ref) {
  return GroqAiService();
});

class GroqAiResponse {
  final String text;
  final bool shouldEscalate;
  final String? escalationReason;
  final Map<String, dynamic>? toolMetadata;

  const GroqAiResponse({
    required this.text,
    this.shouldEscalate = false,
    this.escalationReason,
    this.toolMetadata,
  });
}

/// Customer-support assistant. The model call is made by the
/// `supportAiReply` Cloud Function, which holds the Groq API key as a secret
/// and builds the order context itself, so no key ships inside the app. If
/// the function is unreachable the assistant degrades to canned answers.
class GroqAiService {
  final FirebaseFunctions _functions;

  GroqAiService({FirebaseFunctions? functions})
      : _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'asia-south1');

  /// Generates AI reply for customer support.
  ///
  /// [userOrders] is only used by the offline fallback; the server loads the
  /// customer's real orders itself.
  Future<GroqAiResponse> generateReply({
    required String userPrompt,
    required List<SupportMessageModel> recentHistory,
    required String userName,
    required String userEmail,
    List<OrderModel>? userOrders,
  }) async {
    if (!AppEnv.enableAiSupport) {
      return _generateOfflineFallback(userPrompt, userName, userOrders);
    }

    try {
      final history = <Map<String, String>>[];
      final trimmed = recentHistory.length > 10
          ? recentHistory.sublist(recentHistory.length - 10)
          : recentHistory;
      for (final msg in trimmed) {
        if (msg.sender == SupportSender.user) {
          history.add({'role': 'user', 'content': msg.text});
        } else if (msg.sender == SupportSender.ai ||
            msg.sender == SupportSender.agent) {
          history.add({'role': 'assistant', 'content': msg.text});
        }
      }
      // The caller has already stored the latest prompt in the history.
      if (history.isNotEmpty &&
          history.last['role'] == 'user' &&
          history.last['content'] == userPrompt) {
        history.removeLast();
      }

      final response = await _functions
          .httpsCallable('supportAiReply')
          .call({'userPrompt': userPrompt, 'history': history});
      final data = Map<String, dynamic>.from(response.data as Map);
      final replyText = (data['text'] as String?) ?? '';
      if (replyText.trim().isEmpty) {
        return _generateOfflineFallback(userPrompt, userName, userOrders);
      }

      final shouldEscalate = _checkShouldEscalate(replyText, userPrompt);
      return GroqAiResponse(
        text: replyText.replaceAll('[ESCALATE]', '').trim(),
        shouldEscalate: shouldEscalate,
        escalationReason: shouldEscalate
            ? 'Customer requested human support or issue required manager assistance'
            : null,
        toolMetadata: {
          'model': data['model'],
          'tokens': data['tokens'] ?? 0,
        },
      );
    } catch (e) {
      debugPrint('❌ [GroqAiService] supportAiReply failed: $e');
      return _generateOfflineFallback(userPrompt, userName, userOrders);
    }
  }

  /// Determines if chat should be escalated
  bool _checkShouldEscalate(String aiReply, String userPrompt) {
    if (aiReply.contains('[ESCALATE]')) return true;

    final lower = userPrompt.toLowerCase();
    final escalationKeywords = [
      'talk to human',
      'talk to agent',
      'human agent',
      'speak with human',
      'customer care number',
      'call me',
      'bad service',
      'cheat',
      'fraud',
      'file complaint',
      'manager',
      'human support',
    ];

    return escalationKeywords.any((keyword) => lower.contains(keyword));
  }

  /// Fallback assistant logic if API key is not configured or offline
  GroqAiResponse _generateOfflineFallback(
    String prompt,
    String userName,
    List<OrderModel>? orders,
  ) {
    final lower = prompt.toLowerCase();

    // Check order status intent
    if (lower.contains('order') || lower.contains('track') || lower.contains('where')) {
      if (orders != null && orders.isNotEmpty) {
        final latest = orders.first;
        final items = latest.items.map((i) => i.productName).join(', ');
        return GroqAiResponse(
          text: 'Hello $userName! Here is the latest update on your order:\n\n'
              '📦 **Order ID:** ${latest.id}\n'
              '📌 **Status:** ${latest.orderStatus.toUpperCase()}\n'
              '🛍️ **Items:** $items\n'
              '💰 **Total:** ₹${latest.totalAmount.toStringAsFixed(0)}\n\n'
              'You can track live milestones anytime from your **Orders** tab.',
        );
      } else {
        return GroqAiResponse(
          text: 'Hello $userName, I checked your account and could not find any active orders right now. '
              'If you recently completed checkout, please allow a few minutes for it to reflect in your orders tab.',
        );
      }
    }

    // Return policy intent
    if (lower.contains('return') || lower.contains('refund') || lower.contains('replace')) {
      return const GroqAiResponse(
        text: 'ShopNexa offers a **7-day hassle-free return window** on all eligible items from the delivery date!\n\n'
            '• Items must be unused, unwashed, with all original tags intact.\n'
            '• Once pickup is completed, refunds are credited within **3-5 business days**.\n\n'
            'Would you like to speak to a human support agent for return assistance?',
      );
    }

    // Delivery charges
    if (lower.contains('delivery') || lower.contains('shipping') || lower.contains('charge')) {
      return const GroqAiResponse(
        text: '🚚 **ShopNexa Delivery Details:**\n\n'
            '• **Free Delivery** on all orders above ₹499!\n'
            '• Standard delivery fee of ₹49 applies for orders below ₹499.\n'
            '• Expected delivery time: 3–5 business days.',
      );
    }

    // Human agent intent
    if (lower.contains('human') || lower.contains('agent') || lower.contains('person')) {
      return const GroqAiResponse(
        text: 'Sure! I am connecting you to one of our human support team members. '
            'Please tap the **"Talk to Human Agent"** button above or wait a moment while an agent joins the chat.',
        shouldEscalate: true,
        escalationReason: 'User requested human agent',
      );
    }

    // Default polite response
    return GroqAiResponse(
      text: 'Thank you for reaching out to ShopNexa Support, $userName! 😊\n\n'
          'I can help you with:\n'
          '• Tracking your recent orders\n'
          '• Return and refund policies\n'
          '• Shipping & delivery details\n'
          '• Connecting you to a live human agent\n\n'
          'What would you like assistance with?',
    );
  }
}
