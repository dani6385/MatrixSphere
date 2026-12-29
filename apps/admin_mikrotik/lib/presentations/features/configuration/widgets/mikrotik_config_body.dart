import 'package:admin_mikrotik/presentations/features/configuration/data/mikrotik_config_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MikrotikConfigBody extends StatefulWidget {
  final MikrotikRouterConfig config;
  final List<String> availableShopIds;
  final bool isSaving;
  final ValueChanged<MikrotikRouterConfig> onChanged;
  final Future<void> Function(MikrotikRouterConfig config) onSaveToRtdb;
  final Future<void> Function(String shopId)? onLoadFromRtdb;

  const MikrotikConfigBody({
    super.key,
    required this.config,
    this.availableShopIds = const ['rumahonline-cianjur', 'rajapolah-pump-node'],
    this.isSaving = false,
    required this.onChanged,
    required this.onSaveToRtdb,
    this.onLoadFromRtdb,
  });

  @override
  State<MikrotikConfigBody> createState() => _MikrotikConfigBodyState();
}

class _MikrotikConfigBodyState extends State<MikrotikConfigBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _shopIdCtrl;
  late final TextEditingController _routerNameCtrl;
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _secretCtrl;
  late final TextEditingController _intervalCtrl;
  late final TextEditingController _notesCtrl;

  bool _obscureSecret = true;

  @override
  void initState() {
    super.initState();
    _shopIdCtrl = TextEditingController(text: widget.config.shopId);
    _routerNameCtrl = TextEditingController(text: widget.config.routerName);
    _hostCtrl = TextEditingController(text: widget.config.host);
    _portCtrl = TextEditingController(text: widget.config.apiPort.toString());
    _userCtrl = TextEditingController(text: widget.config.username);
    _secretCtrl = TextEditingController(text: widget.config.passwordOrToken);
    _intervalCtrl =
        TextEditingController(text: widget.config.syncIntervalSec.toString());
    _notesCtrl = TextEditingController(text: widget.config.notes);
  }

  @override
  void didUpdateWidget(covariant MikrotikConfigBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config) {
      _syncControllerIfChanged(_shopIdCtrl, widget.config.shopId);
      _syncControllerIfChanged(_routerNameCtrl, widget.config.routerName);
      _syncControllerIfChanged(_hostCtrl, widget.config.host);
      _syncControllerIfChanged(_portCtrl, widget.config.apiPort.toString());
      _syncControllerIfChanged(_userCtrl, widget.config.username);
      _syncControllerIfChanged(_secretCtrl, widget.config.passwordOrToken);
      _syncControllerIfChanged(
        _intervalCtrl,
        widget.config.syncIntervalSec.toString(),
      );
      _syncControllerIfChanged(_notesCtrl, widget.config.notes);
    }
  }

  void _syncControllerIfChanged(TextEditingController ctrl, String value) {
    if (ctrl.text != value) {
      ctrl.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
  }

  @override
  void dispose() {
    _shopIdCtrl.dispose();
    _routerNameCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _userCtrl.dispose();
    _secretCtrl.dispose();
    _intervalCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  MikrotikRouterConfig _buildCurrentConfig() {
    return widget.config.copyWith(
      shopId: _shopIdCtrl.text.trim(),
      routerName: _routerNameCtrl.text.trim(),
      host: _hostCtrl.text.trim(),
      apiPort: int.tryParse(_portCtrl.text.trim()) ?? widget.config.apiPort,
      username: _userCtrl.text.trim(),
      passwordOrToken: _secretCtrl.text,
      syncIntervalSec:
          int.tryParse(_intervalCtrl.text.trim()) ?? widget.config.syncIntervalSec,
      notes: _notesCtrl.text.trim(),
    );
  }

  void _emitChange() => widget.onChanged(_buildCurrentConfig());

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = _buildCurrentConfig();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Target RTDB per ShopID',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _shopIdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Shop ID',
                      hintText: 'contoh: rumahonline-cianjur',
                      prefixIcon: Icon(Icons.storefront_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _emitChange(),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Shop ID wajib diisi'
                        : null,
                  ),
                  if (widget.availableShopIds.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: widget.availableShopIds.map((id) {
                        final selected = current.shopId == id;
                        return ChoiceChip(
                          label: Text(id),
                          selected: selected,
                          onSelected: (_) {
                            _shopIdCtrl.text = id;
                            _emitChange();
                            widget.onLoadFromRtdb?.call(id);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: current.rtdbPath),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Path RTDB disalin: ${current.rtdbPath}'),
                          ),
                        );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        current.rtdbPath,
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Koneksi RouterOS',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _routerNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama / Identity Router',
                      prefixIcon: Icon(Icons.router_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _emitChange(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _hostCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Host / IP Router',
                            prefixIcon: Icon(Icons.dns_outlined),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => _emitChange(),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Host wajib diisi'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _portCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Port',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => _emitChange(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<MikrotikConnectionProtocol>(
                    segments: const [
                      ButtonSegment(
                        value: MikrotikConnectionProtocol.api,
                        label: Text('API'),
                      ),
                      ButtonSegment(
                        value: MikrotikConnectionProtocol.apiSsl,
                        label: Text('API-SSL'),
                      ),
                      ButtonSegment(
                        value: MikrotikConnectionProtocol.rest,
                        label: Text('REST'),
                      ),
                    ],
                    selected: {current.protocol},
                    onSelectionChanged: (set) {
                      if (set.isEmpty) return;
                      widget.onChanged(current.copyWith(protocol: set.first));
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _userCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username API',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _emitChange(),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _secretCtrl,
                    obscureText: _obscureSecret,
                    decoration: InputDecoration(
                      labelText: 'Password / Token',
                      prefixIcon: const Icon(Icons.key_outlined),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureSecret
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _obscureSecret = !_obscureSecret),
                      ),
                    ),
                    onChanged: (_) => _emitChange(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextFormField(
                    controller: _intervalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Interval Sinkronisasi (detik)',
                      prefixIcon: Icon(Icons.timer_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _emitChange(),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aktifkan Konfigurasi Router'),
                    value: current.isEnabled,
                    onChanged: (v) =>
                        widget.onChanged(current.copyWith(isEnabled: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto-Sync ke RTDB'),
                    value: current.autoSync,
                    onChanged: (v) =>
                        widget.onChanged(current.copyWith(autoSync: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Verifikasi Sertifikat TLS'),
                    value: current.verifyTls,
                    onChanged: (v) =>
                        widget.onChanged(current.copyWith(verifyTls: v)),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Lokasi / POP',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _emitChange(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: widget.isSaving
                  ? null
                  : () async {
                      if (!(_formKey.currentState?.validate() ?? false)) return;
                      await widget.onSaveToRtdb(_buildCurrentConfig());
                    },
              icon: widget.isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_done_outlined),
              label: Text(
                widget.isSaving ? 'Menyimpan ke RTDB...' : 'Simpan ke RTDB',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
