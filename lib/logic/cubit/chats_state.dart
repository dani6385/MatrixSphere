// lib/logic/cubit/chats_state.dart
import '../../models/chat_message_model.dart';
import '../../models/chat_target_model.dart';

class ChatsState {
  final ChatTargetType activeTab;
  final List<ChatTargetModel> members;
  final List<ChatTargetModel> projects;
  final ChatTargetModel? selectedTarget;
  final List<ChatMessageModel> messages;
  final bool isLoadingTargets;
  final bool isLoadingMessages;
  final bool isSending;
  final String? errorMessage;

  const ChatsState({
    this.activeTab = ChatTargetType.member,
    this.members = const <ChatTargetModel>[],
    this.projects = const <ChatTargetModel>[],
    this.selectedTarget,
    this.messages = const <ChatMessageModel>[],
    this.isLoadingTargets = true,
    this.isLoadingMessages = false,
    this.isSending = false,
    this.errorMessage,
  });

  List<ChatTargetModel> get currentTargets =>
      activeTab == ChatTargetType.project ? projects : members;

  ChatsState copyWith({
    ChatTargetType? activeTab,
    List<ChatTargetModel>? members,
    List<ChatTargetModel>? projects,
    ChatTargetModel? selectedTarget,
    bool clearSelectedTarget = false,
    List<ChatMessageModel>? messages,
    bool? isLoadingTargets,
    bool? isLoadingMessages,
    bool? isSending,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatsState(
      activeTab: activeTab ?? this.activeTab,
      members: members ?? this.members,
      projects: projects ?? this.projects,
      selectedTarget:
          clearSelectedTarget ? null : (selectedTarget ?? this.selectedTarget),
      messages: messages ?? this.messages,
      isLoadingTargets: isLoadingTargets ?? this.isLoadingTargets,
      isLoadingMessages: isLoadingMessages ?? this.isLoadingMessages,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}