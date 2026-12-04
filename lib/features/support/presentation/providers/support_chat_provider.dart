import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopnexa/data/models/support_chat_model.dart';
import 'package:shopnexa/data/models/support_message_model.dart';
import 'package:shopnexa/data/models/order_model.dart';
import 'package:shopnexa/data/services/support_chat_service.dart';
import 'package:shopnexa/data/services/groq_ai_service.dart';
import 'package:shopnexa/data/services/order_service.dart';
import 'package:shopnexa/features/auth/presentation/providers/auth_provider.dart';

/// Stream of all chats for the current user
final userSupportChatsProvider = StreamProvider<List<SupportChatModel>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  if (user == null || user.uid.isEmpty) return Stream.value([]);

  final service = ref.watch(supportChatServiceProvider);
  return service.streamUserChats(user.uid);
});

/// Stream of messages for a specific chat ID
final supportMessagesStreamProvider =
    StreamProvider.family<List<SupportMessageModel>, String>((ref, chatId) {
  if (chatId.isEmpty) return Stream.value([]);
  final service = ref.watch(supportChatServiceProvider);
  return service.streamMessages(chatId);
});

/// Stream of all support chats for Admin
final adminSupportChatsStreamProvider =
    StreamProvider.family<List<SupportChatModel>, SupportChatStatus?>(
        (ref, statusFilter) {
  final service = ref.watch(supportChatServiceProvider);
  return service.streamAllChats(filterStatus: statusFilter);
});

/// State of the active customer support chat
class SupportChatState {
  final SupportChatModel? chat;
  final bool isLoading;
  final bool isAiTyping;
  final String? errorMessage;

  const SupportChatState({
    this.chat,
    this.isLoading = false,
    this.isAiTyping = false,
    this.errorMessage,
  });

  SupportChatState copyWith({
    SupportChatModel? chat,
    bool? isLoading,
    bool? isAiTyping,
    String? errorMessage,
  }) {
    return SupportChatState(
      chat: chat ?? this.chat,
      isLoading: isLoading ?? this.isLoading,
      isAiTyping: isAiTyping ?? this.isAiTyping,
      errorMessage: errorMessage,
    );
  }
}

final activeSupportChatProvider =
    StateNotifierProvider<ActiveSupportChatNotifier, SupportChatState>((ref) {
  return ActiveSupportChatNotifier(ref);
});

class ActiveSupportChatNotifier extends StateNotifier<SupportChatState> {
  final Ref _ref;

  ActiveSupportChatNotifier(this._ref) : super(const SupportChatState());

  SupportChatService get _chatService => _ref.read(supportChatServiceProvider);
  GroqAiService get _groqService => _ref.read(groqAiServiceProvider);

  /// Initializes or loads an active chat session
  Future<void> initChat({String? chatId}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final user = _ref.read(currentUserProvider).value;
      final userId = user?.uid ?? 'guest_${DateTime.now().millisecondsSinceEpoch}';
      final userName = user?.fullName.isNotEmpty == true ? user!.fullName : 'Guest Customer';
      final userEmail = user?.email ?? '';

      final chat = await _chatService.getOrCreateActiveChat(
        userId: userId,
        userName: userName,
        userEmail: userEmail,
      );

      state = state.copyWith(chat: chat, isLoading: false);

      // Mark user messages as read
      await _chatService.markAsRead(chatId: chat.id, isAdmin: false);
    } catch (e) {
      debugPrint('Error initializing support chat: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to connect to support. Please try again.',
      );
    }
  }

  /// Sends a user message and triggers Groq AI response
  Future<void> sendMessage(String text) async {
    final currentChat = state.chat;
    if (currentChat == null || text.trim().isEmpty) return;

    final trimmedText = text.trim();

    try {
      // 1. Post user message to Firestore
      await _chatService.sendMessage(
        chatId: currentChat.id,
        sender: SupportSender.user,
        text: trimmedText,
      );

      // 2. If chat is escalated or closed, AI does not automatically reply (waiting for human agent)
      if (currentChat.isEscalated || currentChat.isClosed) {
        return;
      }

      // 3. Set typing indicator
      state = state.copyWith(isAiTyping: true);

      // 4. Fetch user context & recent orders
      final user = _ref.read(currentUserProvider).value;
      final userName = user?.fullName.isNotEmpty == true ? user!.fullName : 'Customer';
      final userEmail = user?.email ?? '';

      List<OrderModel> userOrders = [];
      try {
        final orderService = _ref.read(orderServiceProvider);
        userOrders = orderService.getLocalOrders().where((o) => o.userId == user?.uid).toList();
      } catch (_) {}

      // Get recent message history
      final messagesAsync = _ref.read(supportMessagesStreamProvider(currentChat.id));
      final recentHistory = messagesAsync.value ?? [];

      // 5. Query Groq AI Service
      final aiResult = await _groqService.generateReply(
        userPrompt: trimmedText,
        recentHistory: recentHistory,
        userName: userName,
        userEmail: userEmail,
        userOrders: userOrders,
      );

      // 6. Post AI reply to Firestore
      await _chatService.sendMessage(
        chatId: currentChat.id,
        sender: SupportSender.ai,
        text: aiResult.text,
        toolCalls: aiResult.toolMetadata,
      );

      // 7. Check if AI recommended escalation
      if (aiResult.shouldEscalate) {
        await escalateToHuman(
          reason: aiResult.escalationReason ?? 'Escalated by AI',
        );
      }
    } catch (e) {
      debugPrint('Error sending support message: $e');
    } finally {
      state = state.copyWith(isAiTyping: false);
    }
  }

  /// Escalates the chat to a human admin agent
  Future<void> escalateToHuman({String? reason}) async {
    final currentChat = state.chat;
    if (currentChat == null) return;

    await _chatService.updateChatStatus(
      chatId: currentChat.id,
      status: SupportChatStatus.escalated,
      reason: reason ?? 'Customer requested human agent',
    );

    state = state.copyWith(
      chat: currentChat.copyWith(
        status: SupportChatStatus.escalated,
        escalationReason: reason,
      ),
    );
  }

  /// Closes the chat and marks as resolved
  Future<void> closeChat({int? csatScore}) async {
    final currentChat = state.chat;
    if (currentChat == null) return;

    if (csatScore != null) {
      await _chatService.submitCsat(chatId: currentChat.id, score: csatScore);
    }

    await _chatService.updateChatStatus(
      chatId: currentChat.id,
      status: SupportChatStatus.closed,
    );

    state = state.copyWith(
      chat: currentChat.copyWith(status: SupportChatStatus.closed, csatScore: csatScore),
    );
  }

  /// Submit feedback on AI message (helpful/not helpful)
  Future<void> rateMessage(String messageId, bool isHelpful) async {
    final currentChat = state.chat;
    if (currentChat == null) return;

    await _chatService.updateFeedback(
      chatId: currentChat.id,
      messageId: messageId,
      feedbackUp: isHelpful,
    );
  }
}
