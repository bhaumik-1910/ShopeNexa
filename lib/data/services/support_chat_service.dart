import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:shopnexa/core/constants/app_constants.dart';
import 'package:shopnexa/data/models/support_chat_model.dart';
import 'package:shopnexa/data/models/support_message_model.dart';

final supportChatServiceProvider = Provider<SupportChatService>((ref) {
  final service = SupportChatService(firestore: FirebaseFirestore.instance);
  ref.onDispose(service.dispose);
  return service;
});

class SupportChatService {
  final FirebaseFirestore _firestore;
  final _uuid = const Uuid();

  // In-memory cache & stream controllers for resilient offline / permission fallback
  final Map<String, List<SupportMessageModel>> _localMessagesCache = {};
  final Map<String, StreamController<List<SupportMessageModel>>> _localStreamControllers = {};
  // One live Firestore listener per chat; a repeat call replaces (and cancels)
  // the previous one instead of stacking duplicates.
  final Map<String, StreamSubscription> _messageSubscriptions = {};

  SupportChatService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference get _chatsRef =>
      _firestore.collection(AppConstants.supportChatsCollection);

  CollectionReference _messagesRef(String chatId) =>
      _chatsRef.doc(chatId).collection(AppConstants.supportMessagesSubcollection);

  StreamController<List<SupportMessageModel>> _getStreamController(String chatId) {
    return _localStreamControllers.putIfAbsent(
      chatId,
      () => StreamController<List<SupportMessageModel>>.broadcast(),
    );
  }

  void _notifyLocalMessages(String chatId) {
    final list = _localMessagesCache[chatId] ?? [];
    if (!_getStreamController(chatId).isClosed) {
      _getStreamController(chatId).add(List.unmodifiable(list));
    }
  }

  List<SupportMessageModel> getLocalMessages(String chatId) =>
      _localMessagesCache[chatId] ?? [];

  /// Get or create an active chat session for a user
  Future<SupportChatModel> getOrCreateActiveChat({
    required String userId,
    required String userName,
    required String userEmail,
  }) async {
    try {
      // Look for an existing non-closed chat
      final query = await _chatsRef
          .where('userId', isEqualTo: userId)
          .where('status', whereIn: ['ai_active', 'escalated'])
          .orderBy('lastMessageAt', descending: true)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        final chat = SupportChatModel.fromMap(
          doc.data() as Map<String, dynamic>,
          docId: doc.id,
        );
        // Ensure welcome message is present in local cache
        if ((_localMessagesCache[chat.id] ?? []).isEmpty) {
          await sendSystemOrAiWelcome(chatId: chat.id, userName: userName);
        }
        return chat;
      }

      // Create new chat session
      final chatId = _uuid.v4();
      final now = DateTime.now();
      final newChat = SupportChatModel(
        id: chatId,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        status: SupportChatStatus.aiActive,
        lastMessage: 'Chat started',
        lastMessageAt: now,
        lastMessageSender: SupportSender.system,
        createdAt: now,
      );

      try {
        await _chatsRef.doc(chatId).set(newChat.toMap());
      } catch (_) {}

      // Insert welcome message from AI Nexa
      await sendSystemOrAiWelcome(
        chatId: chatId,
        userName: userName,
      );

      return newChat;
    } catch (e) {
      // Fallback local chat session if offline / permission-denied
      final now = DateTime.now();
      final localChatId = 'local_${DateTime.now().millisecondsSinceEpoch}';
      final localChat = SupportChatModel(
        id: localChatId,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        status: SupportChatStatus.aiActive,
        lastMessage: 'Chat started',
        lastMessageAt: now,
        createdAt: now,
      );

      await sendSystemOrAiWelcome(
        chatId: localChatId,
        userName: userName,
      );

      return localChat;
    }
  }

  /// Sends initial welcome message from Nexa
  Future<void> sendSystemOrAiWelcome({
    required String chatId,
    required String userName,
  }) async {
    final msgId = _uuid.v4();
    final welcomeMsg = SupportMessageModel(
      id: msgId,
      chatId: chatId,
      sender: SupportSender.ai,
      text: 'Hello $userName! 👋 I am Nexa, your ShopNexa AI Assistant.\n\n'
          'How can I help you today? You can ask me about your recent orders, shipping & returns, products, or discounts. '
          'Or tap on one of the quick suggestions below!',
      createdAt: DateTime.now(),
    );

    // Save locally immediately
    final list = _localMessagesCache.putIfAbsent(chatId, () => []);
    if (!list.any((m) => m.id == msgId)) {
      list.add(welcomeMsg);
    }
    _notifyLocalMessages(chatId);

    // Try Firestore silently
    try {
      await _messagesRef(chatId).doc(msgId).set(welcomeMsg.toMap());
    } catch (_) {}
  }

  /// Stream of all chats for a specific user
  Stream<List<SupportChatModel>> streamUserChats(String userId) {
    return _chatsRef
        .where('userId', isEqualTo: userId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return SupportChatModel.fromMap(
          doc.data() as Map<String, dynamic>,
          docId: doc.id,
        );
      }).toList();
    }).handleError((_) => <SupportChatModel>[]);
  }

  /// Stream of all chats for Admin inbox
  Stream<List<SupportChatModel>> streamAllChats({SupportChatStatus? filterStatus}) {
    Query query = _chatsRef.orderBy('lastMessageAt', descending: true);
    if (filterStatus != null) {
      query = query.where('status', isEqualTo: filterStatus.toValue());
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return SupportChatModel.fromMap(
          doc.data() as Map<String, dynamic>,
          docId: doc.id,
        );
      }).toList();
    }).handleError((_) => <SupportChatModel>[]);
  }

  /// Stream of messages for a chat with local fallback
  Stream<List<SupportMessageModel>> streamMessages(String chatId) {
    final controller = _getStreamController(chatId);

    // Immediately push whatever is in local cache
    final initialList = _localMessagesCache[chatId] ?? [];
    controller.add(List.unmodifiable(initialList));

    // Try listening to Firestore
    _messageSubscriptions.remove(chatId)?.cancel();
    _messageSubscriptions[chatId] = _messagesRef(chatId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .listen(
      (snapshot) {
        final docs = snapshot.docs.map((doc) {
          return SupportMessageModel.fromMap(
            doc.data() as Map<String, dynamic>,
            docId: doc.id,
          );
        }).toList();

        if (docs.isNotEmpty) {
          _localMessagesCache[chatId] = docs;
          controller.add(List.unmodifiable(docs));
        } else if ((_localMessagesCache[chatId] ?? []).isNotEmpty) {
          controller.add(List.unmodifiable(_localMessagesCache[chatId]!));
        }
      },
      onError: (e) {
        // Fallback silently to local cache on permission-denied or network errors
        controller.add(List.unmodifiable(_localMessagesCache[chatId] ?? []));
      },
    );

    return controller.stream;
  }

  void dispose() {
    for (final sub in _messageSubscriptions.values) {
      sub.cancel();
    }
    _messageSubscriptions.clear();
    for (final c in _localStreamControllers.values) {
      c.close();
    }
    _localStreamControllers.clear();
  }

  /// Send message to chat
  Future<SupportMessageModel> sendMessage({
    required String chatId,
    required SupportSender sender,
    required String text,
    Map<String, dynamic>? toolCalls,
  }) async {
    final msgId = _uuid.v4();
    final now = DateTime.now();
    final message = SupportMessageModel(
      id: msgId,
      chatId: chatId,
      sender: sender,
      text: text.trim(),
      createdAt: now,
      toolCalls: toolCalls,
    );

    // Save to local cache first
    final list = _localMessagesCache.putIfAbsent(chatId, () => []);
    list.removeWhere((m) => m.id == msgId);
    list.add(message);
    _notifyLocalMessages(chatId);

    // Save message in Firestore subcollection (swallow error if permission denied)
    try {
      await _messagesRef(chatId).doc(msgId).set(message.toMap());

      // Update parent chat doc
      final Map<String, dynamic> updateData = {
        'lastMessage': text.trim(),
        'lastMessageAt': Timestamp.fromDate(now),
        'lastMessageSender': sender.toValue(),
      };

      if (sender == SupportSender.user) {
        updateData['unreadForAdmin'] = FieldValue.increment(1);
      } else if (sender == SupportSender.agent) {
        updateData['unreadForUser'] = FieldValue.increment(1);
      }

      await _chatsRef.doc(chatId).update(updateData).catchError((_) {});
    } catch (_) {}

    return message;
  }

  /// Update chat status (escalated, closed, ai_active)
  Future<void> updateChatStatus({
    required String chatId,
    required SupportChatStatus status,
    String? reason,
  }) async {
    final updateData = <String, dynamic>{
      'status': status.toValue(),
    };
    if (reason != null) {
      updateData['escalationReason'] = reason;
    }

    await _chatsRef.doc(chatId).update(updateData).catchError((_) {});

    // Optionally post a system notice message
    final systemText = status == SupportChatStatus.escalated
        ? '⚠️ This conversation has been escalated to a human support agent. An agent will respond shortly.'
        : status == SupportChatStatus.closed
            ? '✅ This support request has been marked as resolved. Feel free to start a new chat if you have any questions!'
            : '🤖 AI Assistant has resumed this chat.';

    await sendMessage(
      chatId: chatId,
      sender: SupportSender.system,
      text: systemText,
    );
  }

  /// Submit CSAT rating on chat completion
  Future<void> submitCsat({
    required String chatId,
    required int score,
  }) async {
    await _chatsRef.doc(chatId).update({
      'csatScore': score,
    }).catchError((_) {});
  }

  /// Update feedback on AI message (thumbs up / thumbs down)
  Future<void> updateFeedback({
    required String chatId,
    required String messageId,
    required bool feedbackUp,
  }) async {
    await _messagesRef(chatId).doc(messageId).update({
      'feedbackUp': feedbackUp,
    }).catchError((_) {});
  }

  /// Mark chat as read
  Future<void> markAsRead({
    required String chatId,
    required bool isAdmin,
  }) async {
    final updateData = isAdmin
        ? {'unreadForAdmin': 0}
        : {'unreadForUser': 0};
    await _chatsRef.doc(chatId).update(updateData).catchError((_) {});
  }
}
