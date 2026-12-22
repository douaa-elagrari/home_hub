import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/security/sanitizer.dart';
import '../../../core/utils/ids.dart';

class ChatMessage extends Equatable {
  const ChatMessage(this.text, {required this.fromUser, required this.at});
  final String text;
  final bool fromUser;
  final DateTime at;
  @override
  List<Object?> get props => [text, fromUser, at];
}

class ChatState extends Equatable {
  const ChatState({this.messages = const [], this.typing = false, this.notice});
  final List<ChatMessage> messages;
  final bool typing;
  final String? notice;
  @override
  List<Object?> get props => [messages, typing, notice];
}

/// "Hubi" assistant (Rasa REST webhook).
///
/// Security: input is sanitised and length-capped, sends are rate limited,
/// history is bounded, and every chat uses a random conversation id instead
/// of a shared one, so users never see each other's context. No account
/// data is sent to the bot.
class ChatCubit extends Cubit<ChatState> {
  ChatCubit({http.Client? client})
      : _client = client ?? http.Client(),
        super(const ChatState());

  final http.Client _client;
  final String _conversationId = newId();
  DateTime? _last;

  static const _maxLen = 500;
  static const _maxHistory = 100;
  static const _minGap = Duration(milliseconds: 1200);

  Future<void> send(String raw) async {
    final text = Sanitizer.text(raw, maxLength: _maxLen);
    if (text.isEmpty || state.typing) return;
    final now = DateTime.now();
    if (_last != null && now.difference(_last!) < _minGap) {
      emit(ChatState(messages: state.messages, notice: 'chatSlowDown'));
      return;
    }
    _last = now;

    var history = [...state.messages, ChatMessage(text, fromUser: true, at: now)];
    if (history.length > _maxHistory) history = history.sublist(history.length - _maxHistory);
    emit(ChatState(messages: history, typing: true));

    try {
      final resp = await _client
          .post(Uri.parse(AppConfig.chatbotUrl),
              headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
              body: jsonEncode({'sender': _conversationId, 'message': text}))
          .timeout(const Duration(seconds: 30));
      if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
      final data = jsonDecode(resp.body);
      final replies = (data is List ? data : const [])
          .map((m) => Sanitizer.text(m is Map ? m['text']?.toString() : null, maxLength: 2000))
          .where((t) => t.isNotEmpty)
          .map((t) => ChatMessage(t, fromUser: false, at: DateTime.now()))
          .toList();
      if (isClosed) return;
      emit(ChatState(messages: [
        ...history,
        if (replies.isEmpty) ChatMessage('chatNotUnderstood', fromUser: false, at: DateTime.now()) else ...replies,
      ]));
    } catch (_) {
      if (isClosed) return;
      emit(ChatState(messages: [...history, ChatMessage('chatUnavailable', fromUser: false, at: DateTime.now())]));
    }
  }

  void clear() => emit(const ChatState());

  @override
  Future<void> close() {
    _client.close();
    return super.close();
  }
}
