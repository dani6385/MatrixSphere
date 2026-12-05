import 'package:firebase_database/firebase_database.dart';
import 'package:matrix_sphere/config/chats_config.dart';
import 'package:matrix_sphere/models/chat_message_model.dart';
import 'package:matrix_sphere/models/chat_target_model.dart';
import 'package:matrix_sphere/models/chat_thread_summary_model.dart';
import 'package:matrix_sphere/services/chats_rtdb_service.dart';

class ChatsRepository {
  final ChatsRtdbService _service;

  ChatsRepository(this._service);

  String get currentUid => _service.currentUid;

  String _formatGroupLabel(String groupKey) {
    switch (groupKey) {
      case 'matrix_sphere':
        return 'Matrix Sphere';
      case 'seller_sphere':
      case 'seller sphere':
        return 'Seller Sphere';
      case 'shop_sphere':
      case 'shop sphere':
        return 'Shop Sphere';
      case 'admin_mikrotik':
      case 'admin mikrotik':
        return 'Admin Mikrotik';
      case 'client_connect':
      case 'client connect':
        return 'Client_connect';
      default:
        return groupKey;
    }
  }

  List<ChatThreadSummaryModel> extractActiveDirectThreads({
    required Object? rawDirectChats,
    required List<ChatTargetModel> knownMembers,
  }) {
    final String myUid = _service.currentUid;
    if (rawDirectChats is! Map || myUid.isEmpty) {
      return <ChatThreadSummaryModel>[];
    }

    final Map<String, ChatTargetModel> memberById = <String, ChatTargetModel>{
      for (final m in knownMembers) m.id: m,
    };

    final List<ChatThreadSummaryModel> activeThreads =
        <ChatThreadSummaryModel>[];

    rawDirectChats.forEach((dynamic threadIdRaw, dynamic threadDataRaw) {
      final String threadId = threadIdRaw.toString();
      final List<String> parts = threadId.split('_');
      if (!parts.contains(myUid) || threadDataRaw is! Map) return;

      final Object? messagesRaw = threadDataRaw['messages'];
      if (messagesRaw is! Map || messagesRaw.isEmpty) return;

      ChatMessageModel? latestMsg;
      messagesRaw.forEach((dynamic msgId, dynamic msgVal) {
        if (msgVal is Map) {
          final msg = ChatMessageModel.fromMap(msgId.toString(), msgVal);
          if (latestMsg == null || msg.timestampMs >= latestMsg!.timestampMs) {
            latestMsg = msg;
          }
        }
      });

      if (latestMsg == null || latestMsg!.text.trim().isEmpty) return;

      final String peerUid = parts.firstWhere(
        (id) => id.isNotEmpty && id != myUid,
        orElse: () => myUid,
      );

      final ChatTargetModel target =
          memberById[peerUid] ??
          ChatTargetModel(
            id: peerUid,
            title: latestMsg!.senderId == peerUid
                ? latestMsg!.senderName
                : 'Anggota ($peerUid)',
            subtitle: 'Anggota',
            type: ChatTargetType.member,
          );

      activeThreads.add(
        ChatThreadSummaryModel(
          target: target,
          displayName: target.title,
          lastMessage: latestMsg!.text,
          lastTimestampMs: latestMsg!.timestampMs,
        ),
      );
    });

    activeThreads.sort(
      (a, b) => b.lastTimestampMs.compareTo(a.lastTimestampMs),
    );
    return activeThreads;
  }

  List<ChatThreadSummaryModel> extractActiveProjectThreads({
    required Object? rawProjectChats,
    required List<ChatTargetModel> knownProjects,
  }) {
    if (rawProjectChats is! Map) return <ChatThreadSummaryModel>[];

    final Map<String, ChatTargetModel> projectById = <String, ChatTargetModel>{
      for (final p in knownProjects) p.id: p,
    };

    final List<ChatThreadSummaryModel> activeThreads =
        <ChatThreadSummaryModel>[];

    rawProjectChats.forEach((dynamic projectIdRaw, dynamic projectDataRaw) {
      final String projectId = projectIdRaw.toString();
      if (projectDataRaw is! Map) return;

      final Object? messagesRaw = projectDataRaw['messages'];
      if (messagesRaw is! Map || messagesRaw.isEmpty) return;

      ChatMessageModel? latestMsg;
      messagesRaw.forEach((dynamic msgId, dynamic msgVal) {
        if (msgVal is Map) {
          final msg = ChatMessageModel.fromMap(msgId.toString(), msgVal);
          if (latestMsg == null || msg.timestampMs >= latestMsg!.timestampMs) {
            latestMsg = msg;
          }
        }
      });

      if (latestMsg == null || latestMsg!.text.trim().isEmpty) return;

      final ChatTargetModel target =
          projectById[projectId] ??
          ChatTargetModel(
            id: projectId,
            title: 'Project ($projectId)',
            subtitle: 'Project',
            type: ChatTargetType.project,
          );

      activeThreads.add(
        ChatThreadSummaryModel(
          target: target,
          displayName: target.title,
          lastMessage: '${latestMsg!.senderName}: ${latestMsg!.text}',
          lastTimestampMs: latestMsg!.timestampMs,
        ),
      );
    });

    activeThreads.sort(
      (a, b) => b.lastTimestampMs.compareTo(a.lastTimestampMs),
    );
    return activeThreads;
  }

  Stream<List<ChatTargetModel>> streamMembers() {
    final String myUid = _service.currentUid;

    return _service.watchMembers().map((DatabaseEvent event) {
      final Object? raw = event.snapshot.value;
      if (raw is! Map) return <ChatTargetModel>[];

      final Map<String, ChatTargetModel> dedupedMembers =
          <String, ChatTargetModel>{};

      for (final String groupKey in ChatsConfig.memberGroups) {
        final Object? groupValRaw = raw[groupKey];
        if (groupValRaw is! Map) continue;

        final String groupLabel = _formatGroupLabel(groupKey);

        groupValRaw.forEach((dynamic uidKeyRaw, dynamic memberDataRaw) {
          final String uid = uidKeyRaw.toString().trim();
          if (uid.isEmpty || uid == myUid) return;

          final Map<dynamic, dynamic> data = memberDataRaw is Map
              ? memberDataRaw
              : <dynamic, dynamic>{};

          final String name = data['name']?.toString().trim().isNotEmpty == true
              ? data['name'].toString().trim()
              : (data['displayName']?.toString().trim().isNotEmpty == true
                    ? data['displayName'].toString().trim()
                    : 'Anggota ($uid)');

          final String detail = <String>[
            groupLabel,
            if (data['role']?.toString().trim().isNotEmpty == true)
              data['role'].toString().trim(),
            if (data['department']?.toString().trim().isNotEmpty == true)
              data['department'].toString().trim(),
          ].join(' • ');

          dedupedMembers.putIfAbsent(
            uid,
            () => ChatTargetModel(
              id: uid,
              title: name,
              subtitle: detail.isNotEmpty ? detail : groupLabel,
              type: ChatTargetType.member,
            ),
          );
        });
      }

      final List<ChatTargetModel> members = dedupedMembers.values.toList()
        ..sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      return members;
    });
  }

  Stream<List<ChatMessageModel>> streamMessages(ChatTargetModel target) {
    return _service.watchDirectMessages(target.id).map((DatabaseEvent event) {
      final Object? raw = event.snapshot.value;
      if (raw is! Map) return <ChatMessageModel>[];

      final List<ChatMessageModel> messages = <ChatMessageModel>[];
      raw.forEach((dynamic key, dynamic value) {
        if (value is Map) {
          messages.add(ChatMessageModel.fromMap(key.toString(), value));
        }
      });

      messages.sort((a, b) => a.timestampMs.compareTo(b.timestampMs));
      return messages;
    });
  }

  Future<void> sendMessage({
    required ChatTargetModel target,
    required String text,
  }) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final String senderId = _service.currentUid;
    if (senderId.isEmpty) {
      throw StateError('Pengguna belum login.');
    }

    final ChatMessageModel message = ChatMessageModel(
      id: '',
      senderId: senderId,
      senderName: _service.currentSenderName,
      text: trimmed,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
await _service.pushDirectMessage(
      peerUid: target.id,
      payload: message.toMap(),
    );
  }
}