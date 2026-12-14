import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message.dart';
import '../providers/chat_providers.dart';

class ChatState {
  final List<Message> messages;
  final bool isLoading;
  final bool isSending;
  final String streamingText;
  final String? error;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.streamingText = '',
    this.error,
  });
}

class ChatViewModel extends Notifier<ChatState> {
  final String conversationId;

  ChatViewModel(this.conversationId);

  @override
  ChatState build() {
    return const ChatState();
  }

  Future<void> loadMessages() async {
    state = ChatState(
      messages: state.messages,
      isLoading: true,
    );

    try {
      final repository = ref.read(chatRepositoryProvider);
      final messages = await repository.getMessages(conversationId);
      if (!ref.mounted) return;
      state = ChatState(messages: messages);
    } catch (e) {
      if (!ref.mounted) return;
      state = ChatState(
        messages: state.messages,
        error: 'Impossible de charger les messages.',
      );
    }
  }

  Future<void> sendMessage(String content) async {
    content = content.trim();
    if (content.isEmpty || state.isSending || state.isLoading) {
      return;
    }

    final repository = ref.read(chatRepositoryProvider);
    final api = ref.read(apiServiceProvider);

    state = ChatState(
      messages: state.messages,
      isSending: true,
    );

    try {
      final userMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'user',
        content: content,
      );

      if (!ref.mounted) return;
      state = ChatState(
        messages: [...state.messages, userMessage],
        isSending: true,
      );

      final history = state.messages;
      final recentHistory = history.length > 20
          ? history.sublist(history.length - 20)
          : history;

      final buffer = StringBuffer();
      await for (final chunk in api.sendMessageStream(
        recentHistory.map((message) => message.toChatJson()).toList(),
      )) {
        if (!ref.mounted) return;
        buffer.write(chunk);
        state = ChatState(
          messages: state.messages,
          isSending: true,
          streamingText: buffer.toString(),
        );
      }

      final answer = buffer.toString().trim();
      if (answer.isEmpty) {
        throw Exception('Réponse vide');
      }

      if (!ref.mounted) return;
      final assistantMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'assistant',
        content: answer,
      );

      if (!ref.mounted) return;
      state = ChatState(
        messages: [...state.messages, assistantMessage],
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = ChatState(
        messages: state.messages,
        error: 'Impossible de terminer la requête : $e',
      );
    }
  }
}

final chatViewModelProvider =
    NotifierProvider.autoDispose.family<ChatViewModel, ChatState, String>(
  ChatViewModel.new,
);
