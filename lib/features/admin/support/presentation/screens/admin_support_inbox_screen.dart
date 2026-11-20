import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/data/models/support_chat_model.dart';
import 'package:shopnexa/data/services/support_chat_service.dart';
import 'package:shopnexa/features/support/presentation/providers/support_chat_provider.dart';

class AdminSupportInboxScreen extends ConsumerStatefulWidget {
  const AdminSupportInboxScreen({super.key});

  @override
  ConsumerState<AdminSupportInboxScreen> createState() =>
      _AdminSupportInboxScreenState();
}

class _AdminSupportInboxScreenState
    extends ConsumerState<AdminSupportInboxScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Support Inbox'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.grey600,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: '🚨 Escalated'),
            Tab(text: '🤖 AI Active'),
            Tab(text: '✅ Closed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChatList(SupportChatStatus.escalated),
          _buildChatList(SupportChatStatus.aiActive),
          _buildChatList(SupportChatStatus.closed),
        ],
      ),
    );
  }

  Widget _buildChatList(SupportChatStatus status) {
    final chatsAsync = ref.watch(adminSupportChatsStreamProvider(status));

    return chatsAsync.when(
      data: (chats) {
        if (chats.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  status == SupportChatStatus.escalated
                      ? Icons.check_circle_outline
                      : Icons.chat_bubble_outline,
                  size: 48,
                  color: AppColors.grey400,
                ),
                const SizedBox(height: 12),
                Text(
                  status == SupportChatStatus.escalated
                      ? 'No escalated chats pending!'
                      : 'No conversations found',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.grey600,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: chats.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
          itemBuilder: (context, index) {
            final chat = chats[index];
            final timeStr = DateFormat('dd MMM, hh:mm a').format(chat.lastMessageAt);

            return ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: CircleAvatar(
                backgroundColor: chat.isEscalated
                    ? AppColors.warning.withValues(alpha: 0.15)
                    : AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  chat.userName.isNotEmpty
                      ? chat.userName[0].toUpperCase()
                      : 'C',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: chat.isEscalated
                        ? AppColors.warningDark
                        : AppColors.primary,
                  ),
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      chat.userName,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    timeStr,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.grey500,
                    ),
                  ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    chat.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: chat.unreadForAdmin > 0
                          ? AppColors.grey900
                          : AppColors.grey600,
                      fontWeight: chat.unreadForAdmin > 0
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  if (chat.escalationReason != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Reason: ${chat.escalationReason}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.warningDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              trailing: chat.unreadForAdmin > 0
                  ? Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${chat.unreadForAdmin}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : const Icon(Icons.chevron_right, size: 20, color: AppColors.grey400),
              onTap: () {
                // Open Admin Support Chat
                ref
                    .read(supportChatServiceProvider)
                    .markAsRead(chatId: chat.id, isAdmin: true);

                context.push('${RouteNames.adminSupportInbox}/${chat.id}',
                    extra: chat);
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading inbox: $e')),
    );
  }
}
