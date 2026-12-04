import 'package:cloud_firestore/cloud_firestore.dart';
import 'support_message_model.dart';

enum SupportChatStatus { aiActive, escalated, closed }

extension SupportChatStatusX on SupportChatStatus {
  String toValue() {
    switch (this) {
      case SupportChatStatus.aiActive:
        return 'ai_active';
      case SupportChatStatus.escalated:
        return 'escalated';
      case SupportChatStatus.closed:
        return 'closed';
    }
  }

  static SupportChatStatus fromValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'escalated':
        return SupportChatStatus.escalated;
      case 'closed':
        return SupportChatStatus.closed;
      case 'ai_active':
      default:
        return SupportChatStatus.aiActive;
    }
  }

  String get displayName {
    switch (this) {
      case SupportChatStatus.aiActive:
        return 'AI Assistant';
      case SupportChatStatus.escalated:
        return 'Human Agent Required';
      case SupportChatStatus.closed:
        return 'Resolved';
    }
  }
}

class SupportChatModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final SupportChatStatus status;
  final String lastMessage;
  final DateTime lastMessageAt;
  final SupportSender lastMessageSender;
  final int unreadForAdmin;
  final int unreadForUser;
  final int? csatScore;
  final DateTime createdAt;
  final String? escalationReason;

  const SupportChatModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.status,
    required this.lastMessage,
    required this.lastMessageAt,
    this.lastMessageSender = SupportSender.user,
    this.unreadForAdmin = 0,
    this.unreadForUser = 0,
    this.csatScore,
    required this.createdAt,
    this.escalationReason,
  });

  bool get isAiActive => status == SupportChatStatus.aiActive;
  bool get isEscalated => status == SupportChatStatus.escalated;
  bool get isClosed => status == SupportChatStatus.closed;

  factory SupportChatModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return SupportChatModel(
      id: docId ?? map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'Customer',
      userEmail: map['userEmail'] ?? '',
      status: SupportChatStatusX.fromValue(map['status']),
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAt: parseDate(map['lastMessageAt']),
      lastMessageSender: SupportSenderX.fromValue(map['lastMessageSender']),
      unreadForAdmin: (map['unreadForAdmin'] as num?)?.toInt() ?? 0,
      unreadForUser: (map['unreadForUser'] as num?)?.toInt() ?? 0,
      csatScore: (map['csatScore'] as num?)?.toInt(),
      createdAt: parseDate(map['createdAt']),
      escalationReason: map['escalationReason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'status': status.toValue(),
      'lastMessage': lastMessage,
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      'lastMessageSender': lastMessageSender.toValue(),
      'unreadForAdmin': unreadForAdmin,
      'unreadForUser': unreadForUser,
      'csatScore': csatScore,
      'createdAt': Timestamp.fromDate(createdAt),
      if (escalationReason != null) 'escalationReason': escalationReason,
    };
  }

  SupportChatModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    SupportChatStatus? status,
    String? lastMessage,
    DateTime? lastMessageAt,
    SupportSender? lastMessageSender,
    int? unreadForAdmin,
    int? unreadForUser,
    int? csatScore,
    DateTime? createdAt,
    String? escalationReason,
  }) {
    return SupportChatModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      status: status ?? this.status,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessageSender: lastMessageSender ?? this.lastMessageSender,
      unreadForAdmin: unreadForAdmin ?? this.unreadForAdmin,
      unreadForUser: unreadForUser ?? this.unreadForUser,
      csatScore: csatScore ?? this.csatScore,
      createdAt: createdAt ?? this.createdAt,
      escalationReason: escalationReason ?? this.escalationReason,
    );
  }
}
