import 'package:flutter/material.dart';
import 'widgets/setting_appbar.dart';
import 'widgets/setting_body.dart';
import 'widgets/setting_data.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  SettingData _saved = const SettingData();
  late SettingData _draft = _saved;
  bool _isSaving = false;

  bool get _hasChanges => _draft != _saved;

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() {
      _saved = _draft;
      _isSaving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengaturan berhasil disimpan.')),
    );
  }

  void _resetDefault() {
    setState(() => _draft = const SettingData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SettingAppBar(
        hasUnsavedChanges: _hasChanges,
        isSaving: _isSaving,
        onSavePressed: _saveSettings,
        onResetPressed: _resetDefault,
      ),
      body: SettingBody(
        data: _draft,
        onChanged: (next) => setState(() => _draft = next),
        onClearCache: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cache lokal dibersihkan.')),
          );
        },
        onLogout: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Aksi keluar ditekan.')),
          );
        },
      ),
    );
  }
}
