import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  bool _isPopped = false;
  bool _torchOn = false;
  bool _hasError = false;

  late final MobileScannerController _scannerController =
      MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [
      BarcodeFormat.qrCode,
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _popWithValue(String raw) {
    final trimmed = raw.trim();
    if (_isPopped || trimmed.isEmpty || !mounted) return;
    _isPopped = true;
    Navigator.of(context).pop(trimmed);
  }

  Future<void> _openManualInput() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Input Kode Manual'),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (text) => Navigator.of(dialogContext).pop(text.trim()),
          decoration: const InputDecoration(
            labelText: 'Kode QR / Barcode / UID',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Gunakan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (value != null && value.isNotEmpty) {
      _popWithValue(value);
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _scannerController.toggleTorch();
      if (mounted) {
        setState(() => _torchOn = !_torchOn);
      }
    } catch (_) {
      // Abaikan bila kamera belum siap atau tidak mendukung flash.
    }
  }

  Future<void> _switchCamera() async {
    try {
      await _scannerController.switchCamera();
    } catch (_) {
      // Abaikan bila perangkat hanya memiliki satu kamera / tidak mendukung.
    }
  }

  String _resolveErrorMessage(MobileScannerException error) {
    return switch (error.errorCode) {
      MobileScannerErrorCode.unsupported =>
        'Pemindaian kamera tidak didukung di perangkat atau browser ini.',
      MobileScannerErrorCode.permissionDenied =>
        'Izin kamera ditolak. Aktifkan izin kamera pada perangkat/browser '
            'lalu coba lagi.',
      MobileScannerErrorCode.controllerNotAttached =>
        'Kamera belum siap. Silakan coba lagi atau gunakan input manual.',
      _ => error.errorDetails?.message ??
          'Kamera tidak dapat diakses. Gunakan input kode manual.',
    };
  }

  Widget _buildErrorView(BuildContext context, MobileScannerException error) {
    if (!_hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_hasError) {
          setState(() => _hasError = true);
        }
      });
    }

    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 56,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              _resolveErrorMessage(error),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openManualInput,
              icon: const Icon(Icons.keyboard_outlined),
              label: const Text('Input Kode Manual'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR / Barcode'),
        actions: [
          IconButton(
            tooltip: 'Input Manual',
            icon: const Icon(Icons.keyboard_outlined),
            onPressed: _openManualInput,
          ),
          if (!_hasError) ...[
            IconButton(
              tooltip: 'Flash',
              icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
              onPressed: _toggleTorch,
            ),
            IconButton(
              tooltip: 'Ganti Kamera',
              icon: const Icon(Icons.cameraswitch),
              onPressed: _switchCamera,
            ),
          ],
        ],
      ),
      body: MobileScanner(
        controller: _scannerController,
        errorBuilder: _buildErrorView,
        onDetect: (capture) {
          final rawValue = capture.barcodes.firstOrNull?.rawValue;
          if (rawValue != null) {
            _popWithValue(rawValue);
          }
        },
      ),
    );
  }
}
