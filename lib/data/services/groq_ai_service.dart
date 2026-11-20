import 'package:dio/dio.dart';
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

class GroqAiService {
  final Dio _dio;

  GroqAiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.groq.com/openai/v1',
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 25),
                headers: {
                  'Content-Type': 'application/json',
                },
              ),
            );

  static const String _defaultGroqUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  /// Generates AI reply for customer support
  Future<GroqAiResponse> generateReply({
    required String userPrompt,
    required List<SupportMessageModel> recentHistory,
    required String userName,
    required String userEmail,
    List<OrderModel>? userOrders,
  }) async {
    final apiKey = AppEnv.groqApiKey;

    // Check if API key is missing
    if (apiKey.isEmpty) {
      debugPrint('⚠️ [GroqAiService] GROQ_API_KEY is empty in .env');
      return _generateOfflineFallback(userPrompt, userName, userOrders);
    }

    try {
      // 1. Build System Prompt with rich context
      final systemPrompt = _buildSystemPrompt(
        userName: userName,
        userEmail: userEmail,
        orders: userOrders ?? [],
      );

      // 2. Prepare conversation history (last 10 messages)
      final messages = <Map<String, String>>[
        {'role': 'system', 'content': systemPrompt},
      ];

      final trimmedHistory = recentHistory.length > 10
          ? recentHistory.sublist(recentHistory.length - 10)
          : recentHistory;

      for (final msg in trimmedHistory) {
        if (msg.sender == SupportSender.user) {
          messages.add({'role': 'user', 'content': msg.text});
        } else if (msg.sender == SupportSender.ai ||
            msg.sender == SupportSender.agent) {
          messages.add({'role': 'assistant', 'content': msg.text});
        }
      }

      // Add the latest user prompt
      messages.add({'role': 'user', 'content': userPrompt});

      // 3. Make HTTP request to Groq
      final model = AppEnv.groqModel;
      final response = await _dio.post(
        _defaultGroqUrl,
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': model.isNotEmpty ? model : 'llama-3.3-70b-versatile',
          'messages': messages,
          'temperature': 0.3,
          'max_tokens': 600,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        final choices = data['choices'] as List?;
        if (choices != null && choices.isNotEmpty) {
          final replyText =
              choices[0]['message']?['content'] as String? ?? '';

          // Check if AI requested escalation
          final shouldEscalate = _checkShouldEscalate(replyText, userPrompt);
          final escalationReason = shouldEscalate ? 'Customer requested human support or issue required manager assistance' : null;

          return GroqAiResponse(
            text: replyText.replaceAll('[ESCALATE]', '').trim(),
            shouldEscalate: shouldEscalate,
            escalationReason: escalationReason,
            toolMetadata: {
              'model': model,
              'tokens': data['usage']?['total_tokens'] ?? 0,
            },
          );
        }
      }

      return _generateOfflineFallback(userPrompt, userName, userOrders);
    } catch (e, stack) {
      debugPrint('❌ [GroqAiService] Error calling Groq API: $e\n$stack');
      return _generateOfflineFallback(userPrompt, userName, userOrders);
    }
  }

  /// System prompt customized with ShopNexa business policies & user orders
  String _buildSystemPrompt({
    required String userName,
    required String userEmail,
    required List<OrderModel> orders,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
        'You are Nexa, the professional, friendly, and helpful AI Customer Support Assistant for "ShopNexa" — a premium e-commerce app in India.');
    buffer.writeln('Today\'s Date: ${DateTime.now().toLocal().toString().split(' ')[0]}');
    buffer.writeln('Customer Name: $userName');
    buffer.writeln('Customer Email: $userEmail');
    buffer.writeln('\n--- SHOPNEXA STORE POLICIES & INFO ---');
    buffer.writeln('• Currency: Indian Rupee (₹ / INR).');
    buffer.writeln('• Delivery Charges: ₹49 standard. Free delivery on orders above ₹499.');
    buffer.writeln('• Delivery Time: Usually 3 to 5 business days across India.');
    buffer.writeln('• Returns & Exchanges: 7-day hassle-free return window from the delivery date for unwashed/unused items with tags.');
    buffer.writeln('• Refund Timeline: 3–5 business days to original payment method (or UPI/bank) once the return pickup is completed.');
    buffer.writeln('• Cancellation: Allowed directly from the Orders section while the order status is "Pending" or "Confirmed". Once "Shipped", cancellation cannot be done online, but the user can refuse delivery.');
    buffer.writeln('• Payment Methods: UPI, Credit/Debit Cards, Net Banking, and Cash on Delivery (COD).');
    buffer.writeln('\n--- INSTRUCTIONS FOR YOU (NEXA) ---');
    buffer.writeln('1. Be polite, warm, and concise. Use clean bullet points when explaining steps.');
    buffer.writeln('2. When the user asks about their order status, refer to the recent orders listed below. Mention the Order ID, items, status, and amount.');
    buffer.writeln('3. NEVER promise instant refunds or manual overrides yourself. Explain that you can guide them or connect them to a human agent.');
    buffer.writeln('4. If the user wants to speak to a human, is angry, or has an issue you cannot resolve, be polite and include "[ESCALATE]" at the end of your response, offering to connect them to our support team.');

    if (orders.isNotEmpty) {
      buffer.writeln('\n--- RECENT ORDERS OF THIS CUSTOMER ---');
      for (final order in orders.take(5)) {
        final itemsSummary = order.items
            .map((i) => '${i.productName} (x${i.quantity})')
            .join(', ');
        buffer.writeln(
            '• Order ID: ${order.id} | Status: ${order.orderStatus.toUpperCase()} | Total: ₹${order.totalAmount.toStringAsFixed(0)} | Date: ${order.createdAt.toLocal().toString().split(' ')[0]} | Items: $itemsSummary');
      }
    } else {
      buffer.writeln('\n--- CUSTOMER ORDERS ---');
      buffer.writeln('This customer currently has no placed orders in their account.');
    }

    return buffer.toString();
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
