import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/chats_cubit.dart';
import 'package:matrix_sphere/logic/cubit/chats_state.dart';
import 'package:matrix_sphere/models/chat_target_model.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_bubble.dart';

class ChatRoomScreen extends StatefulWidget {
  final ChatTargetModel target;

  const ChatRoomScreen({super.key, required this.target});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final String text = _controller.text.trim();
    if (text.isEmpty) return;

    final bool ok = await context.read<ChatsCubit>().sendMessage(text);
    if (ok && mounted) {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.target.title),
            Text(
              widget.target.subtitle,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
      body: BlocBuilder<ChatsCubit, ChatsState>(
        builder: (context, state) {
          final String myUid = context.read<ChatsCubit>().currentUid;

          return Column(
            children: [
              Expanded(
                child: state.isLoadingMessages
                    ? const Center(child: CircularProgressIndicator())
                    : state.messages.isEmpty
                        ? const SizedBox.shrink()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            itemCount: state.messages.length,
                            itemBuilder: (context, index) {
                              final msg = state.messages[index];
                              return ChatMessageBubble(
                                message: msg,
                                isMine: msg.senderId == myUid,
                              );
                            },
                          ),
              ),
              const Divider(height: 1),
              ChatInputBar(
                controller: _controller,
                targetLabel: widget.target.title,
                enabled: true,
                isSending: state.isSending,
                onSend: _send,
              ),
            ],
          );
        },
      ),
    );
  }
}