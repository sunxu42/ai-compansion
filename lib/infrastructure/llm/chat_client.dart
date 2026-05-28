abstract class ChatClient {
  Stream<String> streamCompletion({
    required List<ChatTurn> messages,
    required String model,
  });
}

class ChatTurn {
  const ChatTurn({required this.role, required this.content});

  final String role;
  final String content;
}
