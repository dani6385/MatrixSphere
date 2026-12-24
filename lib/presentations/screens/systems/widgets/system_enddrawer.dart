import 'package:flutter/material.dart';

class SystemFilterResult {
  final String module;
  final String status;

  const SystemFilterResult({
    required this.module,
    required this.status,
  });
}

class SystemEndDrawer extends StatefulWidget {
  final String initialModule;
  final String initialStatus;
  final ValueChanged<SystemFilterResult>? onApplyFilter;

  const SystemEndDrawer({
    super.key,
    this.initialModule = 'Semua',
    this.initialStatus = 'Semua',
    this.onApplyFilter,
  });

  @override
  State<SystemEndDrawer> createState() => _SystemEndDrawerState();
}

class _SystemEndDrawerState extends State<SystemEndDrawer> {
  late String _selectedModule;
  late String _selectedStatus;

  final List<String> _modules = const [
    'Semua',
    'Shop Sphere',
    'Seller Sphere',
    'Admin Mikrotik',
    'Client Connect',
  ];

  final List<String> _statuses = const [
    'Semua',
    'Pending',
    'Ditinjau',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    _selectedModule = widget.initialModule;
    _selectedStatus = widget.initialStatus;
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter Modul & Status',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'Aplikasi / Modul',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _modules.map((module) {
                  return ChoiceChip(
                    label: Text(module),
                    selected: _selectedModule == module,
                    onSelected: (_) {
                      setState(() => _selectedModule = module);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const Text(
                'Status Penanganan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _statuses.map((status) {
                  return ChoiceChip(
                    label: Text(status),
                    selected: _selectedStatus == status,
                    onSelected: (_) {
                      setState(() => _selectedStatus = status);
                    },
                  );
                }).toList(),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _selectedModule = 'Semua';
                    _selectedStatus = 'Semua';
                  });
                },
                child: const Text('Reset Filter'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  widget.onApplyFilter?.call(
                    SystemFilterResult(
                      module: _selectedModule,
                      status: _selectedStatus,
                    ),
                  );
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Terapkan Filter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
