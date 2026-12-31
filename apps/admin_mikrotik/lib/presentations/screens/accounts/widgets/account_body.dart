import 'package:flutter/material.dart';

class AccountBody extends StatefulWidget {
  final String initialFullName;
  final String initialUsername;
  final String initialRouterHost;
  final String initialApiPort;
  final bool isEditing;
  final bool alertOnDisconnect;
  final ValueChanged<bool>? onToggleDisconnectAlert;
  final void Function({
    required String fullName,
    required String username,
    required String routerHost,
    required String apiPort,
  })? onSubmit;

  const AccountBody({
    super.key,
    this.initialFullName = 'Dani Nurjaman',
    this.initialUsername = 'admin_mikrotik',
    this.initialRouterHost = '192.168.88.1',
    this.initialApiPort = '8728',
    this.isEditing = false,
    this.alertOnDisconnect = true,
    this.onToggleDisconnectAlert,
    this.onSubmit,
  });

  @override
  State<AccountBody> createState() => _AccountBodyState();
}

class _AccountBodyState extends State<AccountBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _userController;
  late final TextEditingController _hostController;
  late final TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialFullName);
    _userController = TextEditingController(text: widget.initialUsername);
    _hostController = TextEditingController(text: widget.initialRouterHost);
    _portController = TextEditingController(text: widget.initialApiPort);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _userController.dispose();
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSubmit?.call(
      fullName: _nameController.text.trim(),
      username: _userController.text.trim(),
      routerHost: _hostController.text.trim(),
      apiPort: _portController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const Text(
            'Identitas Akun',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0.5,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    enabled: widget.isEditing,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _userController,
                    enabled: widget.isEditing,
                    decoration: const InputDecoration(
                      labelText: 'Username Account',
                      prefixIcon: Icon(Icons.alternate_email),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Koneksi RouterOS',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0.5,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _hostController,
                      enabled: widget.isEditing,
                      decoration: const InputDecoration(
                        labelText: 'IP / Host Router',
                        prefixIcon: Icon(Icons.router),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Wajib diisi'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _portController,
                      enabled: widget.isEditing,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'API Port',
                        prefixIcon: Icon(Icons.numbers),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Wajib diisi'
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            elevation: 0.5,
            child: SwitchListTile(
              title: const Text('Notifikasi Router Disconnect'),
              subtitle: const Text('Kirim alert saat sesi API terputus'),
              value: widget.alertOnDisconnect,
              onChanged: widget.onToggleDisconnectAlert,
            ),
          ),
          if (widget.isEditing) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _handleSave,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan Account'),
            ),
          ],
        ],
      ),
    );
  }
}
