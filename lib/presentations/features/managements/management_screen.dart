import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

import 'widgets/management_appbar.dart';
import 'widgets/management_body.dart';
import 'widgets/management_user_result.dart';

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({super.key});

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  final DatabaseReference _matrixEmployeesRef = FirebaseDatabase.instance.ref(
    'matrix/employees',
  );

  bool _isSearching = false;
  String _searchQuery = '';

  final List<WorkerItem> _workers = [
    const WorkerItem(
      id: 'W-001',
      name: 'Dani Nurjaman',
      role: 'Teknisi Pengairan & Kelistrikan',
      department: 'Operasional Lapangan',
      avatarUrl:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
      status: WorkerStatus.active,
    ),
    const WorkerItem(
      id: 'W-002',
      name: 'Rina Kusuma',
      role: 'Network Administrator',
      department: 'Infrastruktur',
      avatarUrl:
          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400',
      status: WorkerStatus.active,
    ),
    const WorkerItem(
      id: 'W-003',
      name: 'Budi Santoso',
      role: 'Teknisi Pompa & Telemetri',
      department: 'Operasional Lapangan',
      avatarUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400',
      status: WorkerStatus.leave,
    ),
  ];

  Future<void> _syncResultToDatabase(ManagementUserResult result) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw FirebaseException(
        plugin: 'firebase_database',
        code: 'unauthenticated',
        message: 'Sesi login belum aktif untuk menulis ke matrix/employees.',
      );
    }

    final employeeRef = _matrixEmployeesRef.child(result.worker.id);
    if (result.action == ManagementFollowUpAction.deleted) {
      await employeeRef.remove();
      return;
    }

    await employeeRef.update({
      'id': result.worker.id,
      'name': result.worker.name,
      'role': result.worker.role,
      'department': result.worker.department,
      'status': result.worker.status.name,
      'updatedAt': ServerValue.timestamp,
      'updatedByUid': user.uid,
    });
  }

  Future<void> _openWorkerFollowUp(WorkerItem worker) async {
    final Object? rawResult = await AppNavigation.pushToManagementUser(context);

    if (!mounted || rawResult is! ManagementUserResult) return;
    final ManagementUserResult result = rawResult;

    setState(() {
      if (result.action == ManagementFollowUpAction.deleted) {
        _workers.removeWhere((w) => w.id == result.worker.id);
      } else if (result.action == ManagementFollowUpAction.updated) {
        final index = _workers.indexWhere((w) => w.id == result.worker.id);
        if (index != -1) {
          _workers[index] = result.worker;
        }
      }
    });

    String message;
    try {
      await _syncResultToDatabase(result);
      final noteSuffix =
          (result.followUpNote != null && result.followUpNote!.isNotEmpty)
          ? ' • Catatan: ${result.followUpNote}'
          : '';
      message = result.action == ManagementFollowUpAction.deleted
          ? '${result.worker.name} dihapus (tersinkron ke matrix/employees).'
          : 'Tindak lanjut ${result.worker.name} tersimpan$noteSuffix';
    } on FirebaseException catch (e) {
      message = 'Perubahan lokal disimpan, gagal sync RTDB (${e.code}).';
    }

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ManagementAppBar(
        isSearching: _isSearching,
        searchController: _searchController,
        onToggleSearch: () {
          setState(() {
            if (_isSearching) {
              _searchController.clear();
              _searchQuery = '';
            }
            _isSearching = !_isSearching;
          });
        },
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onAddWorker: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Form tambah pekerja belum terhubung'),
            ),
          );
        },
      ),
      body: ManagementBody(
        workers: _workers,
        searchQuery: _searchQuery,
        onWorkerTap: _openWorkerFollowUp,
        onWorkerMoreTap: _openWorkerFollowUp,
      ),
    );
  }
}
