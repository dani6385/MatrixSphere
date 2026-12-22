import 'package:flutter/material.dart';
import 'management_body.dart';

enum ManagementFollowUpAction { updated, deleted }

@immutable
class ManagementUserResult {
  final ManagementFollowUpAction action;
  final WorkerItem worker;
  final String? followUpNote;

  const ManagementUserResult({
    required this.action,
    required this.worker,
    this.followUpNote,
  });
}
