import 'package:cloud_firestore/cloud_firestore.dart';

enum SupportSender { user, ai, agent, system }

extension SupportSenderX on SupportSender {
  String toValue() {
    switch (this) {
      case SupportSender.user:
        return 'user';
      case SupportSender.ai:
        return 'ai';
      case SupportSender.agent:
        return 'agent';
      case SupportSender.system:
        return 'system';
    }
  }

  static SupportSender fromValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'user':
        return SupportSender.user;
      case 'ai':
        return SupportSender.ai;
      case 'agent':
        return SupportSender.agent;
      case 'system':
      default:
        return SupportSender.system;
    }
  }
}

class SupportMessageModel {
  final String id;
  final String chatId;
  final SupportSender sender;
  final String text;
  final DateTime createdAt;
  final bool? feedbackUp;
  final Map<String, dynamic>? toolCalls;

  const SupportMessageModel({
    required this.id,
    required this.chatId,
    required this.sender,
    required this.text,
    required this.createdAt,
    this.feedbackUp,
    this.toolCalls,
  });

  bool get isFromUser => sender == SupportSender.user;
  bool get isFromAi => sender == SupportSender.ai;
  bool get isFromAgent => sender == SupportSender.agent;
  bool get isSystem => sender == SupportSender.system;

  factory SupportMessageModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return SupportMessageModel(
      id: docId ?? map['id'] ?? '',
      chatId: map['chatId'] ?? '',
      sender: SupportSenderX.fromValue(map['sender']),
      text: map['text'] ?? '',
      createdAt: parseDate(map['createdAt']),
      feedbackUp: map['feedbackUp'] as bool?,
      toolCalls: map['toolCalls'] != null
          ? Map<String, dynamic>.from(map['toolCalls'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chatId': chatId,
      'sender': sender.toValue(),
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
      'feedbackUp': feedbackUp,
      if (toolCalls != null) 'toolCalls': toolCalls,
    };
  }

  SupportMessageModel copyWith({
    String? id,
    String? chatId,
    SupportSender? sender,
    String? text,
    DateTime? createdAt,
    bool? feedbackUp,
    Map<String, dynamic>? toolCalls,
  }) {
    return SupportMessageModel(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      sender: sender ?? this.sender,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      feedbackUp: feedbackUp ?? this.feedbackUp,
      toolCalls: toolCalls ?? this.toolCalls,
    );
  }
}
