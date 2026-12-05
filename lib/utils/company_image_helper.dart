import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class CompanyImageHelper {
  CompanyImageHelper._();

  static const int logoMaxWidth = 512;
  static const int logoMaxHeight = 512;
  static const int logoQuality = 80;

  static const int bannerMaxWidth = 1280;
  static const int bannerMaxHeight = 720;
  static const int bannerQuality = 75;

  static Future<Future<Uint8List?>> compressToBytes({
    required File file,
    int minWidth = 1080,
    int minHeight = 1080,
    int quality = 75,
  }) async {
    return FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: minWidth,
      minHeight: minHeight,
      quality: quality,
      format: CompressFormat.jpeg,
    );
  }
}