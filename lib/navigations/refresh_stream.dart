import 'dart:async';
import 'package:flutter/foundation.dart';

class RefreshStream extends ChangeNotifier {
  RefreshStream(Stream<dynamic> stream) {
    // Memberi tahu pendengar saat awal dibuat agar status awal langsung dicek
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
    notifyListeners();

    // Mengubah stream menjadi broadcast stream agar aman didengarkan
    // dan memicu `notifyListeners()` setiap kali ada event baru masuk[cite: 12].
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    // Menghentikan langganan stream saat objek dibuang agar memori tetap bersih[cite: 12]
    _subscription.cancel();
    super.dispose();
  }
}
