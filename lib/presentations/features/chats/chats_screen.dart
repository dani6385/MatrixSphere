import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/chats_cubit.dart';
import 'package:matrix_sphere/logic/cubit/chats_state.dart';
import 'package:matrix_sphere/models/chat_target_model.dart';
import 'package:matrix_sphere/models/chat_thread_summary_model.dart';
import 'package:matrix_sphere/utils/chat_time_formatter.dart';
import 'chat_room_screen.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  void _openRoom(BuildContext context, ChatTargetModel target) {
    final ChatsCubit cubit = context.read<ChatsCubit>();
    cubit.selectTarget(target);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<ChatsCubit>.value(
          value: cubit,
          child: ChatRoomScreen(target: target),
        ),
      ),
    );
  }

  void _showNewChatPicker(BuildContext context, ChatsState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        if (state.members.isEmpty) {
          return const SizedBox(
            height: 180,
            child: Center(child: Text('Belum ada anggota tersedia.')),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: state.members.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, index) {
            final ChatTargetModel item = state.members[index];
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(item.title),
              subtitle: Text(item.subtitle),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openRoom(context, item);
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChatsCubit>(
      create: (_) => ChatsCubit()..initChats(),
      child: BlocConsumer<ChatsCubit, ChatsState>(
        listener: (context, state) {
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          }
        },
        builder: (context, state) {
          final List<ChatThreadSummaryModel> conversations =
              state.activeConversations;

          return Scaffold(
            appBar: AppBar(title: const Text('Chats')),
            floatingActionButton: FloatingActionButton(
              onPressed: () => _showNewChatPicker(context, state),
              tooltip: 'Pesan Baru',
              child: const Icon(Icons.edit_outlined),
            ),
            body: state.isLoadingTargets
                ? const Center(child: CircularProgressIndicator())
                : conversations.isEmpty
                ? const SizedBox.shrink()
                : ListView.separated(
                    itemCount: conversations.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final ChatThreadSummaryModel item = conversations[index];
                      final String timeLabel =
                          ChatTimeFormatter.formatThreadTime(
                            item.lastTimestampMs,
                          );

                      return ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          item.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: timeLabel.isEmpty
                            ? null
                            : Text(
                                timeLabel,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                        onTap: () => _openRoom(context, item.target),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
