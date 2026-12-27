class ParentMessage {
  final int id;
  final int studentId;
  final String studentName;
  final String senderName;
  final String? subject;
  final String body;
  final String sentAt;
  final String? readAt;

  ParentMessage({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.senderName,
    this.subject,
    required this.body,
    required this.sentAt,
    this.readAt,
  });

  factory ParentMessage.fromJson(Map<String, dynamic> json) {
    return ParentMessage(
      id: json['id'] as int,
      studentId: json['studentId'] as int,
      studentName: json['studentName'] as String? ?? '',
      senderName: json['senderName'] as String? ?? '',
      subject: json['subject'] as String?,
      body: json['body'] as String? ?? '',
      sentAt: json['sentAt'] as String? ?? '',
      readAt: json['readAt'] as String?,
    );
  }
}
