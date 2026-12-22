import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/managements/widgets/management_body.dart';

import 'widgets/management_user_appbar.dart';
import 'widgets/management_user_body.dart';

class ManagementUserScreen extends StatefulWidget {
  final WorkerItem worker;
  final ValueChanged<WorkerItem>? onWorkerUpdated;
  final ValueChanged<WorkerItem>? onWorkerDeleted;

  const ManagementUserScreen({
    super.key,
    required this.worker,
    this.onWorkerUpdated,
    this.onWorkerDeleted,
  });

  @override
  State<ManagementUserScreen> createState() => _ManagementUserScreenState();
}

class _ManagementUserScreenState extends State<ManagementUserScreen> {
  late WorkerItem _worker;

  @override
  void initState() {
    super.initState();
    _worker = widget.worker;
  }

  void _updateStatus(WorkerStatus newStatus) {
    final updated = WorkerItem(
      id: _worker.id,
      name: _worker.name,
      role: _worker.role,
      department: _worker.department,
      avatarUrl: _worker.avatarUrl,
      status: newStatus,
    );
    setState(() => _worker = updated);
    widget.onWorkerUpdated?.call(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status ${_worker.name} diperbarui')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ManagementUserAppBar(
        title: _worker.name,
        onEditPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Edit data ${_worker.name} belum terhubung')),
          );
        },
        onDeletePressed: widget.onWorkerDeleted == null
            ? null
            : () {
                widget.onWorkerDeleted!(_worker);
                Navigator.of(context).pop();
              },
      ),
      body: ManagementUserBody(
        worker: _worker,
        onStatusChanged: _updateStatus,
      ),
    );
  }
}
