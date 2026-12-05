import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/data/repositories/chats_repository.dart';
import 'package:matrix_sphere/models/chat_message_model.dart';
import 'package:matrix_sphere/models/chat_target_model.dart';
import 'package:matrix_sphere/models/chat_thread_summary_model.dart';
import 'package:matrix_sphere/services/chats_rtdb_service.dart';
import 'chats_state.dart';

class ChatsCubit extends Cubit<ChatsState> {
  final ChatsRtdbService _service;
  final ChatsRepository _repository;

  StreamSubscription<List<ChatTargetModel>>? _membersSub;
  StreamSubscription<DatabaseEvent>? _directChatsSub;
  StreamSubscription<List<ChatMessageModel>>? _messagesSub;

  Object? _latestDirectRaw;

  ChatsCubit({ChatsRtdbService? service, ChatsRepository? repository})
    : _service = service ?? ChatsRtdbService(),
      _repository =
          repository ?? ChatsRepository(service ?? ChatsRtdbService()),
      super(const ChatsState());

  String get currentUid => _repository.currentUid;

  void initChats() {
    emit(state.copyWith(isLoadingTargets: true, clearError: true));

    _membersSub?.cancel();
    _directChatsSub?.cancel();

    _membersSub = _repository.streamMembers().listen(
      (List<ChatTargetModel> members) {
        ChatTargetModel? nextSelected;
        final ChatTargetModel? current = state.selectedTarget;
        if (current != null) {
          for (final item in members) {
            if (item.id == current.id) {
              nextSelected = item;
              break;
            }
          }
        }
        nextSelected ??= members.isNotEmpty ? members.first : null;

        emit(
          state.copyWith(
            members: members,
            isLoadingTargets: false,
            selectedTarget: nextSelected,
          ),
        );
        _recomputeActiveConversations(members: members);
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

    _directChatsSub = _service.watchAllDirectChats().listen(
      (DatabaseEvent event) {
        _latestDirectRaw = event.snapshot.value;
        _recomputeActiveConversations(members: state.members);
      },
      onError: (Object error) {
        emit(state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  void _recomputeActiveConversations({required List<ChatTargetModel> members}) {
    final List<ChatThreadSummaryModel> directThreads = _repository
        .extractActiveDirectThreads(
          rawDirectChats: _latestDirectRaw,
          knownMembers: members,
        );
    emit(state.copyWith(activeConversations: directThreads));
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

    _messagesSub = _repository
        .streamMessages(target)
        .listen(
          (List<ChatMessageModel> messages) {
            emit(state.copyWith(messages: messages, isLoadingMessages: false));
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
      emit(state.copyWith(isSending: false, errorMessage: e.toString()));
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _membersSub?.cancel();
    await _directChatsSub?.cancel();
    await _messagesSub?.cancel();
    return super.close();
  }
}
