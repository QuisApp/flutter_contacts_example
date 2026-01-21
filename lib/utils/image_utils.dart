import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Uint8List fixImageOrientationIsolate(Uint8List imageBytes) {
  try {
    final image = img.decodeImage(imageBytes);
    if (image == null) {
      return imageBytes;
    }

    final orientedImage = img.bakeOrientation(image);

    final isPng =
        imageBytes.length >= 8 &&
        imageBytes[0] == 0x89 &&
        imageBytes[1] == 0x50 &&
        imageBytes[2] == 0x4E &&
        imageBytes[3] == 0x47;

    if (isPng) {
      return Uint8List.fromList(img.encodePng(orientedImage));
    } else {
      return Uint8List.fromList(img.encodeJpg(orientedImage, quality: 95));
    }
  } catch (e) {
    return imageBytes;
  }
}
