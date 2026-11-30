// lib/logic/cubit/chats_cubit.dart
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/chats_repository.dart';
import '../../models/chat_message_model.dart';
import '../../models/chat_target_model.dart';
import '../../services/chats_rtdb_service.dart';
import 'chats_state.dart';

class ChatsCubit extends Cubit<ChatsState> {
  final ChatsRepository _repository;
  StreamSubscription<List<ChatTargetModel>>? _membersSub;
  StreamSubscription<List<ChatTargetModel>>? _projectsSub;
  StreamSubscription<List<ChatMessageModel>>? _messagesSub;

  ChatsCubit({ChatsRepository? repository})
      : _repository = repository ?? ChatsRepository(ChatsRtdbService()),
        super(const ChatsState());

  String get currentUid => _repository.currentUid;

  void initChats() {
    emit(state.copyWith(isLoadingTargets: true, clearError: true));

    _membersSub?.cancel();
    _projectsSub?.cancel();

    _membersSub = _repository.streamMembers().listen(
      (List<ChatTargetModel> members) {
        final ChatTargetModel? nextSelected =
            _resolveSelectedTarget(members: members, projects: state.projects);
        emit(
          state.copyWith(
            members: members,
            isLoadingTargets: false,
            selectedTarget: nextSelected,
          ),
        );
        if (nextSelected != null &&
            state.selectedTarget?.id != nextSelected.id) {
          _listenMessages(nextSelected);
        }
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            isLoadingTargets: false,
            errorMessage: error.toString(),
          ),
        );
      },
    );

    _projectsSub = _repository.streamProjects().listen(
      (List<ChatTargetModel> projects) {
        final ChatTargetModel? nextSelected =
            _resolveSelectedTarget(members: state.members, projects: projects);
        emit(
          state.copyWith(
            projects: projects,
            isLoadingTargets: false,
            selectedTarget: nextSelected,
          ),
        );
        if (nextSelected != null &&
            state.selectedTarget?.id != nextSelected.id) {
          _listenMessages(nextSelected);
        }
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            isLoadingTargets: false,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  ChatTargetModel? _resolveSelectedTarget({
    required List<ChatTargetModel> members,
    required List<ChatTargetModel> projects,
  }) {
    final ChatTargetModel? current = state.selectedTarget;
    if (current != null) {
      final List<ChatTargetModel> pool =
          current.isProject ? projects : members;
      for (final item in pool) {
        if (item.id == current.id) return item;
      }
    }

    final List<ChatTargetModel> activeList =
        state.activeTab == ChatTargetType.project ? projects : members;
    return activeList.isNotEmpty ? activeList.first : null;
  }

  void switchTab(ChatTargetType tab) {
    final List<ChatTargetModel> list =
        tab == ChatTargetType.project ? state.projects : state.members;
    final ChatTargetModel? firstTarget = list.isNotEmpty ? list.first : null;

    emit(
      state.copyWith(
        activeTab: tab,
        selectedTarget: firstTarget,
        clearSelectedTarget: firstTarget == null,
        messages: const <ChatMessageModel>[],
        clearError: true,
      ),
    );

    if (firstTarget != null) {
      _listenMessages(firstTarget);
    } else {
      _messagesSub?.cancel();
    }
  }

  void selectTarget(ChatTargetModel target) {
    emit(
      state.copyWith(
        selectedTarget: target,
        messages: const <ChatMessageModel>[],
        clearError: true,
      ),
    );
    _listenMessages(target);
  }

  void _listenMessages(ChatTargetModel target) {
    _messagesSub?.cancel();
    emit(state.copyWith(isLoadingMessages: true));

    _messagesSub = _repository.streamMessages(target).listen(
      (List<ChatMessageModel> messages) {
        emit(
          state.copyWith(
            messages: messages,
            isLoadingMessages: false,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            isLoadingMessages: false,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  Future<bool> sendMessage(String text) async {
    final ChatTargetModel? target = state.selectedTarget;
    if (target == null || text.trim().isEmpty) return false;

    emit(state.copyWith(isSending: true, clearError: true));
    try {
      await _repository.sendMessage(target: target, text: text);
      emit(state.copyWith(isSending: false));
      return true;
    } catch (e) {
      emit(
        state.copyWith(
          isSending: false,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _membersSub?.cancel();
    await _projectsSub?.cancel();
    await _messagesSub?.cancel();
    return super.close();
  }
}