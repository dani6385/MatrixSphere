import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:shared_core/core/sync_controller.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/mikrotik_config_data.dart';
import 'widgets/mikrotik_config_app_bar.dart';
import 'widgets/mikrotik_config_body.dart';

class MikrotikConfigScreen extends StatefulWidget {
  final String initialShopId;
  final List<String> availableShopIds;
  final Widget? drawer;
  final bool includeSecretInRtdb;

  const MikrotikConfigScreen({
    super.key,
    this.initialShopId = 'rumahonline-cianjur',
    this.availableShopIds = const [
      'rumahonline-cianjur',
      'rajapolah-pump-node',
    ],
    this.drawer,
    this.includeSecretInRtdb = false,
  });

  @override
  State<MikrotikConfigScreen> createState() => _MikrotikConfigScreenState();
}

class _MikrotikConfigScreenState extends State<MikrotikConfigScreen> {
  final SyncController _syncController = SyncController();
  late MikrotikRouterConfig _config;
  late MikrotikRouterConfig _savedSnapshot;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _config = _defaultConfigFor(widget.initialShopId);
    _savedSnapshot = _config;
    _loadFromRtdb(widget.initialShopId);
  }

  @override
  void dispose() {
    _syncController.dispose();
    super.dispose();
  }

  MikrotikRouterConfig _defaultConfigFor(String shopId) {
    final clean = shopId.trim().isEmpty ? 'rumahonline-cianjur' : shopId.trim();
    return sampleRouterConfigs.firstWhere(
      (c) => c.shopId == clean,
      orElse: () => MikrotikRouterConfig(shopId: clean),
    );
  }

  void _handleConfigChanged(MikrotikRouterConfig updated) {
    setState(() {
      _config = updated;
      _hasUnsavedChanges = updated.toRtdbMap(includeSecret: true).toString() !=
          _savedSnapshot.toRtdbMap(includeSecret: true).toString();
    });
  }

  Future<void> _loadFromRtdb(String shopId) async {
    final cleanShop = shopId.trim();
    if (cleanShop.isEmpty) return;

    try {
      await _syncController.run(() async {
        final ref = FirebaseDatabase.instance.ref(
          MikrotikRouterConfig.rtdbPathForShop(cleanShop),
        );
        final snapshot = await ref.get();

        if (!mounted) return;
        if (snapshot.exists && snapshot.value is Map) {
          final loaded = MikrotikRouterConfig.fromRtdbMap(
            snapshot.value as Map<dynamic, dynamic>,
            fallbackShopId: cleanShop,
          );
          setState(() {
            _config = loaded;
            _savedSnapshot = loaded;
            _hasUnsavedChanges = false;
          });
          _showSnack('Konfigurasi RTDB untuk "$cleanShop" dimuat.');
        } else {
          final fallback = _defaultConfigFor(cleanShop);
          setState(() {
            _config = fallback;
            _savedSnapshot = fallback;
            _hasUnsavedChanges = false;
          });
          _showSnack('Belum ada data RTDB untuk "$cleanShop", pakai default.');
        }
      });
    } catch (_) {
      if (!mounted) return;
      _showSnack('Gagal memuat RTDB: ${_syncController.lastError}', isError: true);
    }
  }

  Future<void> _saveToRtdb(MikrotikRouterConfig config) async {
    final cleanShop = config.shopId.trim();
    if (cleanShop.isEmpty) {
      _showSnack('Shop ID wajib diisi sebelum menyimpan.', isError: true);
      return;
    }

    try {
      await _syncController.run(() async {
        final payload = config.copyWith(
          shopId: cleanShop,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );
        final ref = FirebaseDatabase.instance.ref(payload.rtdbPath);
        await ref.set(
          payload.toRtdbMap(includeSecret: widget.includeSecretInRtdb),
        );

        if (!mounted) return;
        setState(() {
          _config = payload;
          _savedSnapshot = payload;
          _hasUnsavedChanges = false;
        });
        _showSnack('Tersimpan ke RTDB: ${payload.rtdbPath}', isSuccess: true);
      });
    } catch (_) {
      if (!mounted) return;
      _showSnack('Gagal menyimpan ke RTDB: ${_syncController.lastError}', isError: true);
    }
  }

  void _handleResetDefault() {
    final fallback = _defaultConfigFor(_config.shopId);
    setState(() {
      _config = fallback;
      _hasUnsavedChanges = true;
    });
    _showSnack('Form direset ke default "${fallback.shopId}".');
  }

  void _showSnack(
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    if (!mounted) return;
    showCenterSnackBar(
      context,
      message,
      isError: isError,
      isSuccess: isSuccess,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _syncController,
      builder: (context, _) {
        final isSaving = _syncController.isSyncing;

        return Scaffold(
          appBar: MikrotikConfigAppBar(
            shopId: _config.shopId,
            hasUnsavedChanges: _hasUnsavedChanges,
            syncController: _syncController,
            onSave: () => _saveToRtdb(_config),
            onTestConnection: () => _loadFromRtdb(_config.shopId),
            onResetDefault: _handleResetDefault,
          ),
          drawer: widget.drawer,
          body: MikrotikConfigBody(
            config: _config,
            availableShopIds: widget.availableShopIds,
            isSaving: isSaving,
            onChanged: _handleConfigChanged,
            onSaveToRtdb: _saveToRtdb,
            onLoadFromRtdb: _loadFromRtdb,
          ),
        );
      },
    );
  }
}
