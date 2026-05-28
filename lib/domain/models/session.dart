class ChatSession {
  const ChatSession({
    required this.id,
    required this.title,
    required this.personaId,
    required this.createdAt,
    required this.updatedAt,
    required this.lastActiveAt,
  });

  final String id;
  final String title;
  final String personaId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime lastActiveAt;
}
