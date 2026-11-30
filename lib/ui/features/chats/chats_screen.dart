import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../logic/cubit/chats_cubit.dart';
import '../../../logic/cubit/chats_state.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_target_selector.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _handleSend(BuildContext context) async {
    final String text = _messageController.text.trim();
    if (text.isEmpty) return;

    final bool sent = await context.read<ChatsCubit>().sendMessage(text);
    if (sent && mounted) {
      _messageController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChatsCubit>(
      create: (_) => ChatsCubit()..initChats(),
      child: BlocConsumer<ChatsCubit, ChatsState>(
        listener: (context, state) {
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }
        },
        builder: (context, state) {
          final ChatsCubit cubit = context.read<ChatsCubit>();

          return Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Chats'),
                  if (state.selectedTarget != null)
                    Text(
                      '${state.selectedTarget!.isProject ? 'Project' : 'Anggota'}: ${state.selectedTarget!.title}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                ],
              ),
            ),
            body: Column(
              children: [
                ChatTargetSelector(
                  activeTab: state.activeTab,
                  targets: state.currentTargets,
                  selectedTarget: state.selectedTarget,
                  onTabChanged: cubit.switchTab,
                  onTargetSelected: cubit.selectTarget,
                ),
                const Divider(height: 1),
                Expanded(
                  child: state.isLoadingTargets
                      ? const Center(child: CircularProgressIndicator())
                      : state.selectedTarget == null
                          ? const Center(
                              child: Text(
                                'Pilih anggota atau project untuk memulai pesan.',
                              ),
                            )
                          : state.isLoadingMessages
                              ? const Center(
                                  child: CircularProgressIndicator(),
                                )
                              : state.messages.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Belum ada pesan. Mulai kirim pesan pertama.',
                                      ),
                                    )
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
                                          isMine: msg.senderId ==
                                              cubit.currentUid,
                                        );
                                      },
                                    ),
                ),
                const Divider(height: 1),
                ChatInputBar(
                  controller: _messageController,
                  targetLabel: state.selectedTarget?.title,
                  enabled: state.selectedTarget != null,
                  isSending: state.isSending,
                  onSend: () => _handleSend(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}