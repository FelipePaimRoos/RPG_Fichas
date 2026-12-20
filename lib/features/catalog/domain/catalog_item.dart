import 'package:app_flutter/shared/utils/parse.dart';

/// Item do catálogo genérico (itens operacionais, acessórios, munições…).
class CatalogItem {
  /// Cria um item de catálogo.
  const CatalogItem({
    required this.nome,
    this.espaco = 1,
    this.campos = const {},
  });

  /// Cria o item a partir de um mapa qualquer do JSON de catálogo.
  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    final campos = <String, String>{};
    for (final entry in json.entries) {
      if (entry.key == 'nome' || entry.key == 'espaco') {
        continue;
      }
      final value = entry.value;
      if (value == null || (value is String && value.isEmpty)) {
        continue;
      }
      final texto = value is List ? value.join(', ') : '$value';
      campos[entry.key.replaceAll('_', ' ')] = texto;
    }
    return CatalogItem(
      nome: json['nome']?.toString() ?? '',
      espaco: _parseEspaco(json['espaco']),
      campos: campos,
    );
  }

  /// Parse tolerante do espaço: alguns itens guardam texto ("0,5").
  static double _parseEspaco(Object? value) => tryParseDouble(value) ?? 1;

  /// Nome do item.
  final String nome;

  /// Espaço/carga ocupado.
  final double espaco;

  /// Campos adicionais do item, em ordem de inserção.
  final Map<String, String> campos;

  String _campo(String chave) {
    final chaveNormalizada = chave.toLowerCase();
    for (final entry in campos.entries) {
      if (entry.key.toLowerCase().replaceAll('_', ' ') == chaveNormalizada) {
        return entry.value;
      }
    }
    return '';
  }

  /// Campos padronizados usados pelo catálogo de explosivos.
  String get mecanismo => _campo('mecanismo');
  String get detonacao => _campo('detonacao');
  String get efeito => _campo('efeito');
  String get dano => _campo('dano');
  String get resistencia => _campo('resistencia');

  /// Campos padronizados usados pelos itens amaldiçoados especiais.
  String get tipo => _campo('tipo');
  String get elemento => _campo('elemento');
  String get equivalenciaDeMaldicao =>
      _campo('equivalencia de maldicao');

  /// Descrição composta na forma do web: `campo: valor | campo: valor`.
  String get descricao => campos.entries
      .map((e) => '${_rotuloCampo(e.key)}: ${e.value}')
      .join(' | ');

  static const Map<String, String> _rotulos = {
    'mecanismo': 'Mecanismo',
    'detonacao': 'Detonação',
    'efeito': 'Efeito',
    'dano': 'Dano',
    'resistencia': 'Resistência',
    'tipo': 'Tipo',
    'elemento': 'Elemento',
    'equivalencia de maldicao': 'Equivalência de maldição',
  };

  static String _rotuloCampo(String chave) {
    final normalizada = chave.toLowerCase();
    return _rotulos[normalizada] ??
        chave
            .split(' ')
            .where((parte) => parte.isNotEmpty)
            .map(
              (parte) =>
                  '${parte[0].toUpperCase()}${parte.substring(1).toLowerCase()}',
            )
            .join(' ');
  }
}
