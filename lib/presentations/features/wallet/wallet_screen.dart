import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/coin_service.dart';
import 'data/wallet_data.dart';
import 'topup_verification_screen.dart';
import 'widgets/wallet_appbar.dart';
import 'widgets/wallet_body.dart';

class WalletScreen extends StatefulWidget {
  final MatrixAppSource appSource;

  const WalletScreen({
    super.key,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final UnifiedService _unifiedService = UnifiedService.instance;
  final ImagePickerService _pickerService = ImagePickerService();
  final ImgbbService _imgbbService = ImgbbService();

  final TextEditingController _customAmountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  WalletData _wallet = const WalletData();
  UserCoinSnapshot _coinSnapshot = const UserCoinSnapshot();
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isUploadingProof = false;
  bool _obscureBalance = false;
  int? _selectedPresetAmount = 50000;
  bool _showCustomAmountField = false;
  final FocusNode _customAmountFocusNode = FocusNode();
  WalletPaymentMethod _selectedMethod = WalletPaymentMethod.bankTransfer;
  String? _activeProofRequestId;
  XFile? _proofFile;
  Uint8List? _proofBytes;
  String? _errorMessage;
  String? _formError;

  /// Top up saldo hanya diizinkan melalui Shop Sphere.
  /// Aplikasi admin_mikrotik, seller_sphere, client_connectivity, dan
  /// matrix_sphere bersifat read-only.
  bool get _canTopup => widget.appSource == MatrixAppSource.shopSphere;

  int get _effectiveAmount {
    final customAmount = WalletData.parseAmountDigits(
      _customAmountController.text,
    );
    if (customAmount > 0) return customAmount;
    return _selectedPresetAmount ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute(AppRoutes.wallet);
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'wallet_screen',
            screenClass: 'WalletScreen',
          )
          .catchError((_) {}),
    );
    unawaited(_loadWallet());
  }

  @override
  void dispose() {
    _customAmountController.dispose();
    _customAmountFocusNode.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<WalletTransactionItem> _parseHistory(
    Object? rawNode, {
    required bool isTopupRequest,
  }) {
    if (rawNode is! Map) return const <WalletTransactionItem>[];
    final items = <WalletTransactionItem>[];
    rawNode.forEach((key, value) {
      if (value is Map) {
        items.add(
          WalletTransactionItem.fromMap(
            id: key.toString(),
            map: value,
            isTopupRequest: isTopupRequest,
          ),
        );
      }
    });
    items.sort((a, b) => (b.createdAtMs ?? 0).compareTo(a.createdAtMs ?? 0));
    return items;
  }

  Future<void> _loadWallet() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw StateError('Sesi pengguna tidak ditemukan.');
      }

      Map<dynamic, dynamic> walletMap = const <dynamic, dynamic>{};
      try {
        final snapshot = await _db.ref('wallets/${user.uid}').get();
        if (snapshot.value is Map) {
          walletMap = snapshot.value as Map;
        }
      } catch (_) {
        // Node `wallets/$uid` mungkin belum ada atau rules belum di-deploy.
      }

      final rawBalance = walletMap['balance'] ?? walletMap['balanceIdr'];
      final num balance = switch (rawBalance) {
        num n => n,
        String s => num.tryParse(s.trim()) ?? 0,
        _ => 0,
      };
      final rawCurrency = walletMap['currency']?.toString().trim();
      final currency = (rawCurrency != null && rawCurrency.isNotEmpty)
          ? rawCurrency.toUpperCase()
          : 'IDR';
      final rawUpdatedAt = walletMap['updatedAt'];
      final int? updatedAtMs = switch (rawUpdatedAt) {
        int i => i,
        num n => n.toInt(),
        String s => int.tryParse(s.trim()),
        _ => null,
      };

      final transactions = _parseHistory(
        walletMap['transactions'],
        isTopupRequest: false,
      );
      final topupRequests = _parseHistory(
        walletMap['topup_requests'],
        isTopupRequest: true,
      );

      UserCoinSnapshot coinSnapshot = const UserCoinSnapshot();
      try {
        coinSnapshot = await CoinService.loadSnapshot(user.uid);
      } catch (_) {}

      String? nextActiveProofId = _activeProofRequestId;
      final stillNeedsProof = nextActiveProofId != null &&
          topupRequests.any(
            (r) =>
                r.id == nextActiveProofId &&
                r.status == 'pending' &&
                r.proofUrl == null,
          );
      if (!stillNeedsProof) {
        final firstAwaiting = topupRequests.where(
          (r) => r.status == 'pending' && r.proofUrl == null,
        );
        nextActiveProofId = firstAwaiting.isNotEmpty
            ? firstAwaiting.first.id
            : null;
      }

      if (!mounted) return;
      setState(() {
        _wallet = WalletData(
          uid: user.uid,
          balance: balance,
          currency: currency,
          updatedAtMs: updatedAtMs,
          transactions: transactions,
          topupRequests: topupRequests,
        );
        _coinSnapshot = coinSnapshot;
        _activeProofRequestId = nextActiveProofId;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat saldo dompet: $e';
      });
    }
  }

  Future<void> _pickProofImage(ImageSource source) async {
    try {
      final picked = await _pickerService.pickSingleXFile(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _proofFile = picked;
        _proofBytes = bytes;
        _formError = null;
      });
    } catch (e) {
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Gagal memilih bukti transfer: $e',
        isError: true,
      );
    }
  }

  Future<void> _submitTopupRequest() async {
    if (!_canTopup || _isSubmitting) return;

    final amount = _effectiveAmount;
    final validationError = WalletData.validateTopupAmount(amount);
    if (validationError != null) {
      setState(() => _formError = validationError);
      return;
    }

    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _formError = 'Sesi pengguna tidak ditemukan.');
      return;
    }

    FocusScope.of(context).unfocus();
    final totalPay = amount + _selectedMethod.adminFee;

    // Konfirmasi pihak user sebelum memproses pengajuan top up
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Top Up'),
        content: Text(
          'Nominal: ${WalletData.formatRupiah(amount)}\n'
          'Metode: ${_selectedMethod.label}\n'
          'Biaya Admin: ${_selectedMethod.adminFee == 0 ? 'Gratis' : WalletData.formatRupiah(_selectedMethod.adminFee)}\n'
          'Total Transfer: ${WalletData.formatRupiah(totalPay)}\n\n'
          'Setelah dikonfirmasi, silakan transfer sesuai nominal lalu '
          'kirimkan bukti transfer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Konfirmasi & Proses'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    showCenterSnackBar(
      context,
      'Konfirmasi diterima. Memproses pengajuan top up...',
    );

    setState(() {
      _isSubmitting = true;
      _formError = null;
    });

    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final payload = WalletTopupPayload(
        uid: user.uid,
        amount: amount,
        method: _selectedMethod,
        note: _noteController.text,
        appSourceKey: widget.appSource.key,
        createdAtMs: nowMs,
      );

      final requestRef = _db
          .ref('wallets/${user.uid}/topup_requests')
          .push();
      await requestRef.set(payload.toRtdbMap());
      final createdId = requestRef.key;

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: '${widget.appSource.key}_wallet_topup_requested',
              route: AppRoutes.wallet,
              params: <String, Object?>{
                'uid': user.uid,
                'request_id': createdId ?? '',
                'amount': amount,
                'admin_fee': _selectedMethod.adminFee,
                'method': _selectedMethod.key,
              },
            )
            .catchError((_) {}),
      );

      if (!mounted) return;
      _customAmountController.clear();
      _noteController.clear();
      setState(() {
        _selectedPresetAmount = 50000;
        _showCustomAmountField = false;
        _activeProofRequestId = createdId;
        _proofFile = null;
        _proofBytes = null;
        _isSubmitting = false;
      });

      showCenterSnackBar(
        context,
        'Pengajuan top up ${WalletData.formatRupiah(amount)} diproses! '
        'Silakan transfer lalu kirim bukti transfer di bawah.',
        isSuccess: true,
        duration: const Duration(seconds: 4),
      );

      await _loadWallet();
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.error,
              message: 'Gagal mengirim pengajuan top up: $e',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _formError = 'Gagal mengirim pengajuan top up: $e';
      });
    }
  }

  Future<void> _submitProofForRequest() async {
    final requestId = _activeProofRequestId?.trim() ?? '';
    final user = _auth.currentUser;
    if (requestId.isEmpty || user == null || _proofFile == null) return;
    if (_isUploadingProof) return;

    setState(() => _isUploadingProof = true);
    try {
      final upload = await _imgbbService.uploadXFile(
        _proofFile!,
        fileName: 'topup_${user.uid}_${DateTime.now().millisecondsSinceEpoch}',
      );
      final proofUrl = upload.displayUrl.isNotEmpty
          ? upload.displayUrl
          : upload.url;

      await _db
          .ref('wallets/${user.uid}/topup_requests/$requestId')
          .update(<String, Object?>{
            'proofUrl': proofUrl,
            'proofStatus': 'uploaded',
            'proofUploadedAt': ServerValue.timestamp,
          });

      // Kirim notifikasi otomatis ke antrean Divisi Keuangan (10/11)
      // melalui node `finance_notifications` agar tidak mengekspos `uid_access`.
      try {
        WalletTransactionItem? req;
        for (final item in _wallet.topupRequests) {
          if (item.id == requestId) {
            req = item;
            break;
          }
        }
        final senderName = (user.displayName?.trim().isNotEmpty == true)
            ? user.displayName!.trim()
            : (user.email?.trim() ?? 'Pengguna');
        final nominalText = req != null
            ? CurrencyFormatter.formatRupiah(req.amount)
            : 'Top Up';

        await _db.ref('finance_notifications/topup_$requestId').set({
          'title': 'Bukti Top Up Masuk',
          'body':
              '$senderName mengirim bukti transfer $nominalText. '
              'Silakan cek & verifikasi.',
          'uid': user.uid,
          'actorName': senderName,
          'requestId': requestId,
          if (req != null) 'amount': req.amount,
          'proofUrl': proofUrl,
          'module': 'Wallet',
          'category': 'approval',
          'severity': 'warning',
          'sourcePath': 'finance_notifications/topup_$requestId',
          'routeTarget': AppRoutes.wallet,
          'isRead': false,
          'createdAt': ServerValue.timestamp,
        });
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _proofFile = null;
        _proofBytes = null;
        _activeProofRequestId = null;
        _isUploadingProof = false;
      });
      showCenterSnackBar(
        context,
        'Bukti transfer berhasil dikirim! Menunggu verifikasi Divisi Keuangan.',
        isSuccess: true,
        duration: const Duration(seconds: 4),
      );
      await _loadWallet();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingProof = false);
      showCenterSnackBar(
        context,
        'Gagal mengirim bukti transfer: $e',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: WalletAppBar(
        portalLabel: widget.appSource.label,
        isBusy: _isLoading || _isSubmitting,
        onRefresh: () => unawaited(_loadWallet()),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => unawaited(_loadWallet()),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : WalletBody(
              wallet: _wallet,
              coinSnapshot: _coinSnapshot,
              obscureBalance: _obscureBalance,
              selectedPresetAmount: _selectedPresetAmount,
              showCustomAmountField: _showCustomAmountField,
              customAmountFocusNode: _customAmountFocusNode,
              effectiveAmount: _effectiveAmount,
              selectedMethod: _selectedMethod,
              customAmountController: _customAmountController,
              noteController: _noteController,
              isSubmitting: _isSubmitting,
              isUploadingProof: _isUploadingProof,
              formError: _formError,
              canTopup: _canTopup,
              activeProofRequestId: _activeProofRequestId,
              proofBytes: _proofBytes,
              proofFileName: _proofFile?.name,
              onPickProofGallery: () =>
                  unawaited(_pickProofImage(ImageSource.gallery)),
              onPickProofCamera: () =>
                  unawaited(_pickProofImage(ImageSource.camera)),
              onRemoveProof: () => setState(() {
                _proofFile = null;
                _proofBytes = null;
              }),
              onSelectProofRequest: (reqId) => setState(() {
                _activeProofRequestId = reqId;
                _proofFile = null;
                _proofBytes = null;
              }),
              onSubmitProof: () => unawaited(_submitProofForRequest()),
              onOpenVerification:
                  widget.appSource == MatrixAppSource.matrixSphere
                  ? () => unawaited(
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const TopupVerificationScreen(),
                        ),
                      ),
                    )
                  : null,
              onToggleObscureBalance: () =>
                  setState(() => _obscureBalance = !_obscureBalance),
              onSelectPreset: (amount) {
                // Gunakan clear() (selection offset 0) sebelum unfocus()
                // agar tidak memicu TextEditingValue.empty (offset -1) saat
                // DOM input dilepas di Flutter Web.
                _customAmountController.clear();
                FocusScope.of(context).unfocus();
                setState(() {
                  _selectedPresetAmount = amount;
                  _showCustomAmountField = false;
                  _formError = null;
                });
              },
              onSelectCustomAmount: () {
                setState(() {
                  _selectedPresetAmount = null;
                  _showCustomAmountField = true;
                  _formError = null;
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _customAmountFocusNode.requestFocus();
                });
              },
              onCustomAmountChanged: (_) {
                setState(() {
                  _selectedPresetAmount = null;
                  _formError = null;
                });
              },
              onSelectMethod: (method) =>
                  setState(() => _selectedMethod = method),
              onSubmitTopup: () => unawaited(_submitTopupRequest()),
              onRefresh: _loadWallet,
            ),
    );
  }
}
