import 'dart:async';

/// Menunda eksekusi callback hingga tidak ada panggilan baru selama [delay].
///
/// Berguna untuk kolom pencarian (`TextField.onChanged`) atau input filter
/// agar tidak mengirim query berlebihan ke Firebase RTDB.
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 350)});

  final Duration delay;
  Timer? _timer;

  /// Menjalankan [action] setelah jeda [delay]. Panggilan sebelumnya dibatalkan.
  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  /// Status apakah masih ada timer yang menunggu eksekusi.
  bool get isPending => _timer?.isActive ?? false;

  /// Membatalkan timer aktif tanpa menjalankan callback.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  /// Alias dari [cancel], panggil di `State.dispose()`.
  void dispose() => cancel();
}
