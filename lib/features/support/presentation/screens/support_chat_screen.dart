import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/data/models/support_chat_model.dart';
import 'package:shopnexa/data/services/support_chat_service.dart';
import 'package:shopnexa/features/support/presentation/providers/support_chat_provider.dart';
import 'package:shopnexa/features/support/presentation/widgets/chat_bubble.dart';
import 'package:shopnexa/features/support/presentation/widgets/escalation_banner.dart';
import 'package:shopnexa/features/support/presentation/widgets/typing_indicator.dart';

class SupportChatScreen extends ConsumerStatefulWidget {
  final String? chatId;

  const SupportChatScreen({super.key, this.chatId});

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isComposing = false;

  final List<String> _quickSuggestions = [
    '📦 Where is my latest order?',
    '↩️ How do returns work?',
    '🚚 Delivery charges & timing',
    '💳 Payment methods supported',
    '🎧 Talk to a human agent',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(activeSupportChatProvider.notifier).initChat(chatId: widget.chatId);
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _handleSendMessage(String text) {
    if (text.trim().isEmpty) return;
    _textController.clear();
    setState(() => _isComposing = false);

    ref.read(activeSupportChatProvider.notifier).sendMessage(text);

    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  void _showCsatDialog() {
    int selectedRating = 5;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Rate Your Experience',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'How satisfied were you with Nexa AI Support today?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.grey600),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1;
                  return IconButton(
                    icon: Icon(
                      starVal <= selectedRating ? Icons.star : Icons.star_border,
                      color: AppColors.starColor,
                      size: 32,
                    ),
                    onPressed: () {
                      setDialogState(() => selectedRating = starVal);
                    },
                  );
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                ref.read(activeSupportChatProvider.notifier).closeChat();
                if (mounted) context.pop();
              },
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                ref
                    .read(activeSupportChatProvider.notifier)
                    .closeChat(csatScore: selectedRating);
                if (mounted) context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(activeSupportChatProvider);
    final activeChat = chatState.chat;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: AppColors.grey900),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nexa Support',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.grey900,
                  ),
                ),
                Text(
                  activeChat?.isEscalated == true
                      ? 'Live Support Specialist'
                      : 'Always Online • AI Powered',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: activeChat?.isEscalated == true
                        ? AppColors.warningDark
                        : AppColors.secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.grey800),
            onSelected: (val) {
              if (val == 'close') {
                _showCsatDialog();
              } else if (val == 'escalate') {
                ref.read(activeSupportChatProvider.notifier).escalateToHuman();
              }
            },
            itemBuilder: (ctx) => [
              if (activeChat?.isEscalated != true)
                const PopupMenuItem(
                  value: 'escalate',
                  child: Row(
                    children: [
                      Icon(Icons.headset_mic, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text('Talk to Human Agent'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'close',
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 18, color: AppColors.secondary),
                    SizedBox(width: 8),
                    Text('End Chat & Rate'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: chatState.isLoading && activeChat == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Top escalation / status banner
                if (activeChat != null)
                  EscalationBanner(
                    chat: activeChat,
                    onEscalate: () => ref
                        .read(activeSupportChatProvider.notifier)
                        .escalateToHuman(),
                    onClose: _showCsatDialog,
                  ),

                // Conversation Message List
                Expanded(
                  child: activeChat == null
                      ? const Center(child: Text('Connecting to Nexa Support...'))
                      : Consumer(
                          builder: (context, ref, child) {
                            final messagesStream = ref.watch(
                                supportMessagesStreamProvider(activeChat.id));

                            return messagesStream.when(
                              data: (messages) {
                                WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _scrollToBottom());

                                return ListView.builder(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.only(
                                      top: 12, bottom: 12),
                                  itemCount: messages.length +
                                      (chatState.isAiTyping ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index < messages.length) {
                                      final msg = messages[index];
                                      return ChatBubble(
                                        message: msg,
                                        onFeedback: msg.isFromAi
                                            ? (val) => ref
                                                .read(activeSupportChatProvider
                                                    .notifier)
                                                .rateMessage(msg.id, val)
                                            : null,
                                      );
                                    } else {
                                      return const TypingIndicator();
                                    }
                                  },
                                );
                              },
                              loading: () => const Center(
                                  child: CircularProgressIndicator()),
                              error: (e, _) {
                                final localMsgs = ref
                                    .read(supportChatServiceProvider)
                                    .getLocalMessages(activeChat.id);

                                if (localMsgs.isNotEmpty) {
                                  return ListView.builder(
                                    controller: _scrollController,
                                    padding: const EdgeInsets.only(
                                        top: 12, bottom: 12),
                                    itemCount: localMsgs.length +
                                        (chatState.isAiTyping ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index < localMsgs.length) {
                                        final msg = localMsgs[index];
                                        return ChatBubble(
                                          message: msg,
                                          onFeedback: msg.isFromAi
                                              ? (val) => ref
                                                  .read(activeSupportChatProvider
                                                      .notifier)
                                                  .rateMessage(msg.id, val)
                                              : null,
                                        );
                                      } else {
                                        return const TypingIndicator();
                                      }
                                    },
                                  );
                                }

                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.cloud_off_rounded,
                                            size: 48, color: AppColors.grey400),
                                        SizedBox(height: 12),
                                        Text(
                                          'Connecting to Nexa AI...',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        SizedBox(height: 6),
                                        Text(
                                          'Type any question below and Nexa AI will assist you immediately!',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.grey600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),

                // Quick suggestions chips
                _buildQuickChips(),

                // Bottom Input Bar
                _buildInputBar(activeChat),
              ],
            ),
    );
  }

  Widget _buildQuickChips() {
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _quickSuggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final suggestion = _quickSuggestions[index];
          return ActionChip(
            label: Text(
              suggestion,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.grey800,
                fontWeight: FontWeight.w500,
              ),
            ),
            backgroundColor: AppColors.grey100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppColors.grey300.withValues(alpha: 0.5)),
            ),
            onPressed: () => _handleSendMessage(suggestion),
          );
        },
      ),
    );
  }

  Widget _buildInputBar(SupportChatModel? activeChat) {
    final isClosed = activeChat?.isClosed == true;

    if (isClosed) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.grey100,
          border: Border(top: BorderSide(color: AppColors.grey300)),
        ),
        child: Center(
          child: ElevatedButton.icon(
            onPressed: () => ref
                .read(activeSupportChatProvider.notifier)
                .initChat(),
            icon: const Icon(Icons.add_comment_outlined, size: 18),
            label: const Text('Start New Conversation'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.grey300.withValues(alpha: 0.5)),
                ),
                child: TextField(
                  controller: _textController,
                  textInputAction: TextInputAction.send,
                  onChanged: (val) {
                    setState(() => _isComposing = val.trim().isNotEmpty);
                  },
                  onSubmitted: _handleSendMessage,
                  decoration: const InputDecoration(
                    hintText: 'Ask Nexa about orders, returns...',
                    hintStyle: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.grey500,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                onPressed: _isComposing
                    ? () => _handleSendMessage(_textController.text)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
