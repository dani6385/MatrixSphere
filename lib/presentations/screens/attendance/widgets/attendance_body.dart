// matrixsphere/lib/peresentation/screens/attendance/widgets/attendance_body.dart
import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

enum _AttendanceStatus {
  clockIn('clock_in', 'Masuk', Icons.login_rounded),
  clockOut('clock_out', 'Pulang', Icons.logout_rounded),
  permission('permission', 'Izin', Icons.event_note_outlined),
  sick('sick', 'Sakit', Icons.medical_services_outlined);

  final String code;
  final String label;
  final IconData icon;
  const _AttendanceStatus(this.code, this.label, this.icon);
}

class _AttendanceRecordItem {
  final String employeeId;
  final String employeeName;
  final String roleLabel;
  final _AttendanceStatus status;
  final String notes;
  final DateTime timestamp;

  const _AttendanceRecordItem({
    required this.employeeId,
    required this.employeeName,
    required this.roleLabel,
    required this.status,
    required this.notes,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'employeeId': employeeId,
        'employeeName': employeeName,
        'role': roleLabel,
        'status': status.code,
        'statusLabel': status.label,
        'notes': notes,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };
}

class AttendanceBody extends StatefulWidget {
  final Future<Map<String, dynamic>?> Function(String employeeCode)?
      onLookupEmployee;
  final Future<void> Function(Map<String, dynamic> record)?
      onAttendanceSubmitted;

  const AttendanceBody({
    super.key,
    this.onLookupEmployee,
    this.onAttendanceSubmitted,
  });

  @override
  State<AttendanceBody> createState() => _AttendanceBodyState();
}

class _AttendanceBodyState extends State<AttendanceBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final List<_AttendanceRecordItem> _records = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int _countByStatus(_AttendanceStatus target) =>
      _records.where((item) => item.status == target).length;

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss • ${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  Future<void> _submitAttendance({
    required String rawCode,
    required _AttendanceStatus status,
    String? customName,
    String? customRole,
    String? notes,
  }) async {
    final code = rawCode.trim();
    if (code.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    String resolvedName = (customName ?? '').trim();
    String resolvedRole = (customRole ?? '').trim();

    if (widget.onLookupEmployee != null &&
        (resolvedName.isEmpty || resolvedRole.isEmpty)) {
      try {
        final found = await widget.onLookupEmployee!(code);
        if (found != null) {
          if (resolvedName.isEmpty) {
            resolvedName = (found['displayName'] ??
                    found['name'] ??
                    found['employeeName'] ??
                    '')
                .toString()
                .trim();
          }
          if (resolvedRole.isEmpty) {
            resolvedRole =
                (found['matrixRole'] ?? found['role'] ?? 'Pekerja')
                    .toString()
                    .trim();
          }
        }
      } catch (_) {}
    }

    if (resolvedName.isEmpty) {
      resolvedName = 'Pekerja ($code)';
    }
    if (resolvedRole.isEmpty) {
      resolvedRole = 'Pekerja';
    }

    final record = _AttendanceRecordItem(
      employeeId: code,
      employeeName: resolvedName,
      roleLabel: resolvedRole,
      status: status,
      notes: (notes ?? '').trim(),
      timestamp: DateTime.now(),
    );

    try {
      if (widget.onAttendanceSubmitted != null) {
        await widget.onAttendanceSubmitted!(record.toMap());
      }

      if (!mounted) return;
      setState(() {
        _records.insert(0, record);
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Absensi ${status.label}: $resolvedName ($resolvedRole)',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mencatat absensi: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _openAttendanceDialog({
    _AttendanceStatus initialStatus = _AttendanceStatus.clockIn,
  }) async {
    final codeController = TextEditingController();
    final nameController = TextEditingController();
    final roleController = TextEditingController();
    final notesController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var selectedStatus = initialStatus;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> scanFromCamera() async {
              try {
                final scanned = await Navigator.of(ctx).push<String>(
                  MaterialPageRoute(builder: (_) => const BarcodeScanPage()),
                );
                if (scanned != null && scanned.trim().isNotEmpty) {
                  setDialogState(() {
                    codeController.text = scanned.trim();
                  });
                }
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text('Gagal membuka kamera scan: $e')),
                  );
              }
            }

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.fact_check_outlined),
                  SizedBox(width: 8),
                  Expanded(child: Text('Catat Kehadiran Pekerja')),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<_AttendanceStatus>(
                        initialValue: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Kehadiran',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: _AttendanceStatus.values
                            .map(
                              (st) => DropdownMenuItem(
                                value: st,
                                child: Text(st.label),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedStatus = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: codeController,
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'ID / Kode QR Pekerja',
                          hintText: 'Scan QR atau ketik ID pekerja...',
                          prefixIcon: const Icon(Icons.qr_code_2),
                          suffixIcon: IconButton(
                            tooltip: 'Scan via Kamera',
                            icon: const Icon(Icons.camera_alt_outlined),
                            onPressed: scanFromCamera,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'ID / kode pekerja wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama Pekerja (Opsional)',
                          hintText: 'Otomatis jika ID terdaftar',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: roleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Jabatan / Peran (Opsional)',
                          hintText: 'Contoh: HRD, Bendahara, Staff',
                          prefixIcon: Icon(Icons.work_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesController,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (formKey.currentState?.validate() ?? false) {
                            Navigator.of(dialogContext).pop(true);
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Catatan (Opsional)',
                          hintText: 'Keterangan keterlambatan, tugas, dll.',
                          prefixIcon: Icon(Icons.notes_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      await _submitAttendance(
        rawCode: codeController.text,
        status: selectedStatus,
        customName: nameController.text,
        customRole: roleController.text,
        notes: notesController.text,
      );
    }

    codeController.dispose();
    nameController.dispose();
    roleController.dispose();
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.how_to_reg_outlined),
              text: _records.isEmpty
                  ? 'Attendance'
                  : 'Attendance (${_records.length})',
            ),
            const Tab(
              icon: Icon(Icons.history_outlined),
              text: 'History',
            ),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildAttendanceTab(context),
              _buildHistoryTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceTab(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _isSubmitting
                ? null
                : () => _openAttendanceDialog(
                      initialStatus: _AttendanceStatus.clockIn,
                    ),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(
              _isSubmitting
                  ? 'Menyimpan Absensi...'
                  : 'Scan QR / Input Absensi Pekerja',
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : () => _openAttendanceDialog(
                            initialStatus: _AttendanceStatus.clockIn,
                          ),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Masuk'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : () => _openAttendanceDialog(
                            initialStatus: _AttendanceStatus.clockOut,
                          ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Pulang'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBadge(
                    label: 'Masuk',
                    count: _countByStatus(_AttendanceStatus.clockIn),
                    color: Colors.green,
                  ),
                  _StatBadge(
                    label: 'Pulang',
                    count: _countByStatus(_AttendanceStatus.clockOut),
                    color: Colors.blue,
                  ),
                  _StatBadge(
                    label: 'Izin',
                    count: _countByStatus(_AttendanceStatus.permission),
                    color: Colors.orange,
                  ),
                  _StatBadge(
                    label: 'Sakit',
                    count: _countByStatus(_AttendanceStatus.sick),
                    color: Colors.red,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Catatan Hari Ini (${_records.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_records.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() => _records.clear()),
                            child: const Text('Bersihkan'),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _records.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.assignment_ind_outlined,
                                  size: 44,
                                  color: theme.colorScheme.outline,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Belum ada catatan absensi.\nTekan tombol Scan QR / Input di atas.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: _records.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 12),
                            itemBuilder: (context, index) {
                              final item = _records[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(item.status.icon),
                                title: Text(
                                  '${item.employeeName} • ${item.status.label}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'ID: ${item.employeeId} • ${item.roleLabel}\n'
                                  '${_formatTime(item.timestamp)}'
                                  '${item.notes.isNotEmpty ? '\nCatatan: ${item.notes}' : ''}',
                                ),
                                isThreeLine: true,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    if (_records.isEmpty) {
      return const Center(
        child: Text('Belum ada riwayat absensi pada sesi ini.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _records.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = _records[index];
        return ListTile(
          leading: Icon(item.status.icon),
          title: Text(item.employeeName),
          subtitle: Text(
            '${item.status.label} • ${item.roleLabel} • ${_formatTime(item.timestamp)}',
          ),
          trailing: Text(item.employeeId),
        );
      },
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatBadge({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}