import 'dart:typed_data';

import 'package:app_flutter/shared/platform/file_gateway.dart';
import 'package:file_picker/file_picker.dart';

/// Implementação multiplataforma com diálogos nativos do `file_picker`.
class PlatformFileGateway implements FileGateway {
  @override
  Future<String?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final location = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
    return location?.toString();
  }
}
