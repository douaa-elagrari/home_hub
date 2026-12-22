import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/widgets.dart';
import '../cubit/chat_cubit.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => ChatCubit(), child: const _ChatView());
}

class _ChatView extends StatefulWidget {
  const _ChatView();
  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    context.read<ChatCubit>().send(_input.text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suggestions = ['chatSuggest1', 'chatSuggest2', 'chatSuggest3'];
    return Scaffold(
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          const CircleAvatar(radius: 16, child: Icon(Icons.smart_toy_outlined, size: 18)),
          const SizedBox(width: 8),
          Text(context.tr('assistant')),
        ]),
        actions: [IconButton(tooltip: context.tr('clearChat'), icon: const Icon(Icons.delete_sweep_outlined), onPressed: context.read<ChatCubit>().clear)],
      ),
      body: BlocConsumer<ChatCubit, ChatState>(
        listener: (context, s) {
          if (s.notice != null) showSnack(context, s.notice!, error: true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scroll.hasClients) {
              _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
            }
          });
        },
        builder: (context, s) => Column(children: [
          Expanded(
            child: s.messages.isEmpty
                ? ListView(padding: const EdgeInsets.all(24), children: [
                    const Icon(Icons.smart_toy_outlined, size: 64),
                    const SizedBox(height: 12),
                    Text(context.tr('chatIntro'), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 20),
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      for (final k in suggestions) ActionChip(label: Text(context.tr(k)), onPressed: () => context.read<ChatCubit>().send(context.tr(k))),
                    ]),
                  ])
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: s.messages.length + (s.typing ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == s.messages.length) return _Bubble(text: '…', mine: false);
                      final m = s.messages[i];
                      return _Bubble(text: m.fromUser ? m.text : context.tr(m.text), mine: m.fromUser);
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    maxLength: 500,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(hintText: context.tr('typeMessage'), counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: context.tr('send'), onPressed: s.typing ? null : _send, icon: const Icon(Icons.send_rounded)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine});
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SelectableText(text, style: TextStyle(color: mine ? Colors.white : scheme.onSurface)),
      ),
    );
  }
}
