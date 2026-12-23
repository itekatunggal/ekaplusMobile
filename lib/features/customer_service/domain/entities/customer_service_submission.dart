enum CustomerServiceSubmissionType { feedback, complaint }

enum CustomerServiceSubmissionStatus { waiting, replied, finished }

class CustomerServiceMessage {
  const CustomerServiceMessage({
    required this.id,
    required this.message,
    required this.senderType,
    required this.sentAt,
    required this.isRead,
    this.senderName,
  });

  final int id;
  final String message;
  final String senderType;
  final DateTime sentAt;
  final bool isRead;
  final String? senderName;

  bool get isCustomer => senderType.toLowerCase() == 'customer';
}

class CustomerServiceSubmission {
  const CustomerServiceSubmission({
    required this.id,
    required this.resourceId,
    required this.type,
    required this.status,
    required this.name,
    required this.category,
    required this.message,
    required this.createdAt,
    this.attachmentReference,
    this.adminName,
    this.adminReply,
    this.repliedAt,
    this.messages = const [],
  });

  final String id;
  final int resourceId;
  final CustomerServiceSubmissionType type;
  final CustomerServiceSubmissionStatus status;
  final String name;
  final String category;
  final String message;
  final DateTime createdAt;
  final String? attachmentReference;
  final String? adminName;
  final String? adminReply;
  final DateTime? repliedAt;
  final List<CustomerServiceMessage> messages;

  bool get hasReply =>
      status != CustomerServiceSubmissionStatus.waiting ||
      messages.any((item) => !item.isCustomer) ||
      adminReply?.trim().isNotEmpty == true;
}
