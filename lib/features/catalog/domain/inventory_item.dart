/// Item genérico do inventário da ficha.
class InventoryItem {
  /// Cria um item de inventário.
  const InventoryItem({
    this.nome = '',
    this.espaco = 1,
    this.descricao = '',
    this.maldicoes = const [],
  });

  /// Cria o item a partir do JSON do web (`inventario`).
  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
    nome: (json['nome'] ?? '') as String,
    espaco: (json['espaco'] as num?)?.toDouble() ?? 1,
    descricao: (json['descricao'] ?? '') as String,
    maldicoes: _stringList(json['maldicoes']),
  );

  /// Nome do item.
  final String nome;

  /// Espaço/carga ocupado.
  final double espaco;

  /// Descrição.
  final String descricao;

  /// Nomes das maldições aplicadas.
  final List<String> maldicoes;

  /// Converte para o JSON do web.
  Map<String, dynamic> toJson() => {
    'nome': nome,
    'espaco': espaco,
    'descricao': descricao,
    'maldicoes': maldicoes,
  };

  /// Cópia com campos alterados.
  InventoryItem copyWith({
    String? nome,
    double? espaco,
    String? descricao,
    List<String>? maldicoes,
  }) => InventoryItem(
    nome: nome ?? this.nome,
    espaco: espaco ?? this.espaco,
    descricao: descricao ?? this.descricao,
    maldicoes: maldicoes ?? this.maldicoes,
  );

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    if (value is String && value.isNotEmpty) {
      return value
          .split(',')
          .map((nome) => nome.trim())
          .where((nome) => nome.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }
}
