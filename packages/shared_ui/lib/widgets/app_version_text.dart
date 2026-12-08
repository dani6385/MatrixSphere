import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppVersionText extends StatelessWidget {
  final TextStyle? style;

  const AppVersionText({super.key, this.style});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Text('Versi ...', style: style);
        }
        final info = snapshot.data!;
        return Text(
          'v${info.version} (build ${info.buildNumber})',
          style: style,
        );
      },
    );
  }
}