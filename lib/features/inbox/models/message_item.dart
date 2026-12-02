/// Data model for a single anonymous message in Inbox, Pesan, Story, and Arsip.
class MessageItem {
  final String id;
  final String nglId;
  final String nglName;
  final String text;
  final DateTime createdAt;
  final bool isRead;
  final bool isArchived;

  const MessageItem({
    required this.id,
    required this.nglId,
    required this.nglName,
    required this.text,
    required this.createdAt,
    this.isRead = false,
    this.isArchived = false,
  });

  MessageItem copyWith({
    String? id,
    String? nglId,
    String? nglName,
    String? text,
    DateTime? createdAt,
    bool? isRead,
    bool? isArchived,
  }) {
    return MessageItem(
      id: id ?? this.id,
      nglId: nglId ?? this.nglId,
      nglName: nglName ?? this.nglName,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
