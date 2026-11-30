import 'package:firebase_database/firebase_database.dart';
import '../../models/chat_message_model.dart';
import '../../models/chat_target_model.dart';
import '../../services/chats_rtdb_service.dart';

class ChatsRepository {
  final ChatsRtdbService _service;

  ChatsRepository(this._service);

  String get currentUid => _service.currentUid;

  String _formatGroupLabel(String groupKey) {
    switch (groupKey) {
      case 'matrix_member':
        return 'Matrix';
      case 'seller':
      case 'seller_sphere':
        return 'Seller';
      case 'shop':
      case 'shop_sphere':
        return 'Shop';
      case 'admin_mikrotik':
      case 'admin mikrotik':
        return 'Admin Mikrotik';
      case 'client':
        return 'Client';
      default:
        return groupKey;
    }
  }

  Stream<List<ChatTargetModel>> streamMembers() {
    final String myUid = _service.currentUid;

    return _service.watchMembers().map((DatabaseEvent event) {
      final Object? raw = event.snapshot.value;
      if (raw is! Map) return <ChatTargetModel>[];

      final Map<String, ChatTargetModel> dedupedMembers =
          <String, ChatTargetModel>{};

      raw.forEach((dynamic groupKeyRaw, dynamic groupValRaw) {
        if (groupValRaw is! Map) return;
        final String groupKey = groupKeyRaw.toString().trim();
        final String groupLabel = _formatGroupLabel(groupKey);

        groupValRaw.forEach((dynamic memberKeyRaw, dynamic memberDataRaw) {
          final Map<dynamic, dynamic> data = memberDataRaw is Map
              ? memberDataRaw
              : <dynamic, dynamic>{};

          final String uid = (data['uid']?.toString().trim().isNotEmpty == true)
              ? data['uid'].toString().trim()
              : memberKeyRaw.toString().trim();

          if (uid.isEmpty || uid == myUid) return;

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
      });

      final List<ChatTargetModel> members = dedupedMembers.values.toList()
        ..sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      return members;
    });
  }

  Stream<List<ChatTargetModel>> streamProjects() {
    return _service.watchProjects().map((DatabaseEvent event) {
      final Object? raw = event.snapshot.value;
      if (raw is! Map) return <ChatTargetModel>[];

      final List<ChatTargetModel> projects = <ChatTargetModel>[];
      raw.forEach((dynamic key, dynamic value) {
        final String projectId = key.toString();
        if (projectId.isEmpty) return;

        final Map<dynamic, dynamic> data = value is Map
            ? value
            : <dynamic, dynamic>{};
        final String name = data['name']?.toString().trim().isNotEmpty == true
            ? data['name'].toString().trim()
            : (data['title']?.toString().trim().isNotEmpty == true
                  ? data['title'].toString().trim()
                  : 'Project ($projectId)');
        final String status =
            data['status']?.toString().trim().isNotEmpty == true
            ? 'Status: ${data['status'].toString().trim()}'
            : 'Project';

        projects.add(
          ChatTargetModel(
            id: projectId,
            title: name,
            subtitle: status,
            type: ChatTargetType.project,
          ),
        );
      });

      projects.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
      return projects;
    });
  }

  Stream<List<ChatMessageModel>> streamMessages(ChatTargetModel target) {
    final Stream<DatabaseEvent> sourceStream = target.isProject
        ? _service.watchProjectMessages(target.id)
        : _service.watchDirectMessages(target.id);

    return sourceStream.map((DatabaseEvent event) {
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

    if (target.isProject) {
      await _service.pushProjectMessage(
        projectId: target.id,
        payload: message.toMap(),
      );
    } else {
      await _service.pushDirectMessage(
        peerUid: target.id,
        payload: message.toMap(),
      );
    }
  }
}
