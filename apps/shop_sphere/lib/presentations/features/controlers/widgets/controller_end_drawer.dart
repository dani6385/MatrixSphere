import 'package:flutter/material.dart';

class ControllerEndDrawer extends StatelessWidget {
  final String controllerName;
  final String operatorLabel;
  final String engineStatus;
  final String? controllerBannerUrl;
  final String? controllerPhotoUrl;
  final VoidCallback? onEmergencyLock;
  final VoidCallback? onReconnect;

  const ControllerEndDrawer({
    super.key,
    this.controllerName = 'RouterOS API Engine',
    this.operatorLabel = 'Dani Nurjaman • MatrixSessionAuth',
    this.engineStatus = 'Active • GMT+7',
    this.controllerBannerUrl,
    this.controllerPhotoUrl,
    this.onEmergencyLock,
    this.onReconnect,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner Controller + Foto Controller
          SizedBox(
            height: 205,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                controllerBannerUrl != null && controllerBannerUrl!.isNotEmpty
                    ? Image.network(
                        controllerBannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _fallbackControllerBanner(colorScheme),
                      )
                    : _fallbackControllerBanner(colorScheme),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                color: colorScheme.surfaceContainerHighest,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: controllerPhotoUrl != null &&
                                      controllerPhotoUrl!.isNotEmpty
                                  ? Image.network(
                                      controllerPhotoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.settings_input_component,
                                        size: 30,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.settings_input_component,
                                      size: 30,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    controllerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    operatorLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.86),
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.lightBlueAccent,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      engineStatus,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                const ListTile(
                  leading: Icon(Icons.lan),
                  title: Text('Transport Mode'),
                  subtitle: Text('API 8728 / RTDB Sync'),
                ),
                ListTile(
                  leading: const Icon(Icons.refresh),
                  title: const Text('Reconnect Session'),
                  onTap: onReconnect,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Emergency Control Lock'),
                  subtitle: const Text('Blokir eksekusi perintah jarak jauh'),
                  onTap: onEmergencyLock,
                ),
              ],
            ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'UnifiedService • Crashlytics Monitored',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackControllerBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.secondary, scheme.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
