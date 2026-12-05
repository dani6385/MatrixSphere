import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/chat_target_model.dart';

class ChatTargetSelector extends StatelessWidget {
  final ChatTargetType activeTab;
  final List<ChatTargetModel> targets;
  final ChatTargetModel? selectedTarget;
  final ValueChanged<ChatTargetType> onTabChanged;
  final ValueChanged<ChatTargetModel> onTargetSelected;

  const ChatTargetSelector({
    super.key,
    required this.activeTab,
    required this.targets,
    required this.selectedTarget,
    required this.onTabChanged,
    required this.onTargetSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: SegmentedButton<ChatTargetType>(
            segments: const <ButtonSegment<ChatTargetType>>[
              ButtonSegment<ChatTargetType>(
                value: ChatTargetType.member,
                icon: Icon(Icons.person_outline),
                label: Text('Anggota'),
              ),
              ButtonSegment<ChatTargetType>(
                value: ChatTargetType.project,
                icon: Icon(Icons.folder_copy_outlined),
                label: Text('Semua Project'),
              ),
            ],
            selected: <ChatTargetType>{activeTab},
            onSelectionChanged: (Set<ChatTargetType> selection) {
              if (selection.isNotEmpty) {
                onTabChanged(selection.first);
              }
            },
          ),
        ),
        SizedBox(
          height: 54,
          child: targets.isEmpty
              ? Center(
                  child: Text(
                    activeTab == ChatTargetType.project
                        ? 'Belum ada project tersedia'
                        : 'Belum ada anggota lain',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: targets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final ChatTargetModel item = targets[index];
                    final bool isSelected = selectedTarget?.id == item.id &&
                        selectedTarget?.type == item.type;

                    return ChoiceChip(
                      selected: isSelected,
                      avatar: Icon(
                        item.isProject
                            ? Icons.work_outline
                            : Icons.account_circle_outlined,
                        size: 18,
                      ),
                      label: Text(item.title),
                      onSelected: (_) => onTargetSelected(item),
                    );
                  },
                ),
        ),
      ],
    );
  }
}