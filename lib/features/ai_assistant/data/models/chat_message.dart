import 'package:cloud_firestore/cloud_firestore.dart';

enum ChatMessageRole {
  user,
  assistant,
  system,
}

enum ChatMessageStatus {
  sending,
  sent,
  error,
}

enum ChatAttachmentType {
  image,
  pdf,
  word,
  other,
}

abstract final class ChatConversationStatus {
  static const active = 'active';
  static const processing = 'processing';
  static const closed = 'closed';
}

abstract final class ChatSender {
  static const user = 'user';
  static const assistant = 'assistant';
}

class ChatAttachment {
  const ChatAttachment({
    required this.id,
    required this.name,
    required this.type,
    required this.mimeType,
    this.localPath,
    this.downloadUrl,
    this.bytes,
  });

  final String id;
  final String name;
  final ChatAttachmentType type;
  final String mimeType;
  final String? localPath;
  final String? downloadUrl;
  final List<int>? bytes;

  bool get isImage => type == ChatAttachmentType.image;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'mimeType': mimeType,
      if (downloadUrl != null) 'downloadUrl': downloadUrl,
    };
  }

  factory ChatAttachment.fromFirestore(Map<String, dynamic> data) {
    return ChatAttachment(
      id: data['id'] as String? ?? '',
      name: data['name'] as String? ?? 'Fayl',
      type: _attachmentTypeFromString(data['type'] as String?),
      mimeType: data['mimeType'] as String? ?? 'application/octet-stream',
      downloadUrl: data['downloadUrl'] as String?,
    );
  }

  ChatAttachment copyWith({
    String? id,
    String? name,
    ChatAttachmentType? type,
    String? mimeType,
    String? localPath,
    String? downloadUrl,
    List<int>? bytes,
  }) {
    return ChatAttachment(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      mimeType: mimeType ?? this.mimeType,
      localPath: localPath ?? this.localPath,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      bytes: bytes ?? this.bytes,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.createdAt,
    this.status = ChatMessageStatus.sent,
    this.attachments = const [],
  });

  final String id;
  final String conversationId;
  final ChatMessageRole role;
  final String content;
  final DateTime createdAt;
  final ChatMessageStatus status;
  final List<ChatAttachment> attachments;

  bool get isUser => role == ChatMessageRole.user;
  bool get isAssistant => role == ChatMessageRole.assistant;
  bool get hasFailed => status == ChatMessageStatus.error;
  bool get isPending => status == ChatMessageStatus.sending;

  Map<String, dynamic> toFirestore() {
    return {
      'messageId': id,
      'conversationId': conversationId,
      'sender': _roleToSender(role),
      'text': content,
      'attachments': attachments.map((a) => a.toFirestore()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ChatMessage.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final attachmentsRaw = data['attachments'];
    final attachments = attachmentsRaw is List
        ? attachmentsRaw
            .whereType<Map>()
            .map((item) => ChatAttachment.fromFirestore(
                  Map<String, dynamic>.from(item),
                ))
            .toList()
        : const <ChatAttachment>[];

    return ChatMessage(
      id: id,
      conversationId: data['conversationId'] as String? ?? '',
      role: _senderToRole(data['sender'] as String?),
      content: data['text'] as String? ?? '',
      createdAt: _timestampToDate(data['createdAt']),
      attachments: attachments,
    );
  }

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    ChatMessageRole? role,
    String? content,
    DateTime? createdAt,
    ChatMessageStatus? status,
    List<ChatAttachment>? attachments,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      attachments: attachments ?? this.attachments,
    );
  }
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessage,
    this.status = ChatConversationStatus.active,
  });

  final String id;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? lastMessage;
  final String status;

  bool get isProcessing => status == ChatConversationStatus.processing;

  Map<String, dynamic> toFirestore() {
    return {
      'conversationId': id,
      'userId': userId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      if (lastMessage != null) 'lastMessage': lastMessage,
      'status': status,
    };
  }

  factory ChatConversation.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return ChatConversation(
      id: id,
      userId: data['userId'] as String? ?? '',
      createdAt: _timestampToDate(data['createdAt']),
      updatedAt: _timestampToDate(data['updatedAt']),
      lastMessage: data['lastMessage'] as String?,
      status: data['status'] as String? ?? ChatConversationStatus.active,
    );
  }

  ChatConversation copyWith({
    String? id,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastMessage,
    String? status,
  }) {
    return ChatConversation(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessage: lastMessage ?? this.lastMessage,
      status: status ?? this.status,
    );
  }
}

DateTime _timestampToDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.now();
}

ChatMessageRole _senderToRole(String? sender) {
  switch (sender) {
    case ChatSender.assistant:
      return ChatMessageRole.assistant;
    case ChatSender.user:
    default:
      return ChatMessageRole.user;
  }
}

String _roleToSender(ChatMessageRole role) {
  switch (role) {
    case ChatMessageRole.assistant:
      return ChatSender.assistant;
    case ChatMessageRole.user:
    case ChatMessageRole.system:
      return ChatSender.user;
  }
}

ChatAttachmentType _attachmentTypeFromString(String? value) {
  switch (value) {
    case 'image':
      return ChatAttachmentType.image;
    case 'pdf':
      return ChatAttachmentType.pdf;
    case 'word':
      return ChatAttachmentType.word;
    default:
      return ChatAttachmentType.other;
  }
}
