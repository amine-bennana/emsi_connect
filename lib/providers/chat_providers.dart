import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/conversation.dart';
import '../repositories/chat_repository.dart';
import '../services/api_service.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(Supabase.instance.client);
});

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

final conversationsProvider = FutureProvider.autoDispose<List<Conversation>>(
  (ref) async {
    final repository = ref.watch(chatRepositoryProvider);
    return repository.getConversations();
  },
);
