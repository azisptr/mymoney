import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Kompres foto struk menjadi JPEG berukuran sekitar 300 KB sebelum diunggah.
class ImageCompressor {
  ImageCompressor._();

  /// Target ukuran (batas keras PRD: 500 KB).
  static const int targetBytes = 300 * 1024;

  static Future<Uint8List> compressReceipt(String path) async {
    var quality = 85;
    var maxSide = 1600;
    Uint8List? result;

    while (quality >= 40) {
      result = await FlutterImageCompress.compressWithFile(
        path,
        minWidth: maxSide,
        minHeight: maxSide,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (result != null && result.length <= targetBytes) return result;
      quality -= 15;
      if (quality < 60) maxSide = 1280;
    }

    if (result == null) {
      throw Exception('Gagal memproses gambar. Coba foto lain.');
    }
    return result;
  }

  static String sizeLabel(int bytes) {
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}
