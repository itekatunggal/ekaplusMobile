enum CustomerServiceSubmissionType { feedback, complaint }

enum CustomerServiceSubmissionStatus { waiting, replied }

class CustomerServiceSubmission {
  const CustomerServiceSubmission({
    required this.id,
    required this.type,
    required this.status,
    required this.name,
    required this.category,
    required this.message,
    required this.createdAt,
    this.attachmentName,
    this.adminName,
    this.adminReply,
    this.repliedAt,
  });

  final String id;
  final CustomerServiceSubmissionType type;
  final CustomerServiceSubmissionStatus status;
  final String name;
  final String category;
  final String message;
  final DateTime createdAt;
  final String? attachmentName;
  final String? adminName;
  final String? adminReply;
  final DateTime? repliedAt;

  bool get hasReply =>
      status == CustomerServiceSubmissionStatus.replied &&
      adminReply?.trim().isNotEmpty == true;
  factory CustomerServiceSubmission.fromJson(Map<String, dynamic> json) =>
      CustomerServiceSubmission(
        id: json['id'] as String,
        type: CustomerServiceSubmissionType.values.byName(
          json['type'] as String,
        ),
        status: CustomerServiceSubmissionStatus.values.byName(
          json['status'] as String,
        ),
        name: json['name'] as String,
        category: json['category'] as String,
        message: json['message'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        attachmentName: json['attachment_name'] as String?,
        adminName: json['admin_name'] as String?,
        adminReply: json['admin_reply'] as String?,
        repliedAt: DateTime.tryParse(json['replied_at']?.toString() ?? ''),
      );
}
