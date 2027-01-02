import 'package:flutter/widgets.dart';

/// Helper breakpoint responsif untuk menyesuaikan tata letak potret, lanskap,
/// tablet, dan desktop di seluruh aplikasi Matrix Sphere.
class ResponsiveHelper {
  ResponsiveHelper._();

  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 1024;
  static const double wideDesktopBreakpoint = 1440;

  static Size sizeOf(BuildContext context) => MediaQuery.sizeOf(context);

  static double widthOf(BuildContext context) => sizeOf(context).width;

  static bool isPortrait(BuildContext context) {
    final size = sizeOf(context);
    return size.height >= size.width;
  }

  static bool isLandscape(BuildContext context) {
    final size = sizeOf(context);
    return size.width > size.height;
  }

  static bool isMobile(BuildContext context) =>
      widthOf(context) < tabletBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = widthOf(context);
    return width >= tabletBreakpoint && width < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      widthOf(context) >= desktopBreakpoint;

  /// Menentukan jumlah kolom grid adaptif dari lebar yang tersedia.
  static int adaptiveGridColumns(
    double availableWidth, {
    int mobile = 2,
    int tablet = 3,
    int desktop = 4,
    int wide = 5,
  }) {
    if (availableWidth >= wideDesktopBreakpoint) return wide;
    if (availableWidth >= desktopBreakpoint) return desktop;
    if (availableWidth >= tabletBreakpoint) return tablet;
    return mobile;
  }

  /// Lebar maksimum konten agar tampilan desktop tetap nyaman dibaca.
  static double contentMaxWidth(BuildContext context) {
    final width = widthOf(context);
    if (width >= wideDesktopBreakpoint) return 1280;
    if (width >= desktopBreakpoint) return 1080;
    return width;
  }
}
