import 'dart:typed_data';

/// Porta de arquivos — esconde as diferenças dos diálogos nativos.
abstract interface class FileGateway {
  /// Pergunta ao usuário onde salvar e grava os bytes com o tipo informado.
  /// Retorna o caminho gravado ou null quando cancelado.
  Future<String?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  });
}
