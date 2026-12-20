import 'package:app_flutter/features/catalog/domain/progression.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/rules/derived.dart';
import 'package:app_flutter/shared/domain/dice.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Renderiza a ficha completa em um documento PDF A4.
abstract final class CharacterPdfExporter {
  /// Gera os bytes do PDF para [character].
  static Future<List<int>> build(
    Character character,
    List<ProgressionRow> progressao,
  ) async {
    final derivados = computeDerived(character, progressao);
    final atributos = {
      for (final atributo in character.atributos) atributo.nome: atributo.valor,
    };
    final documento = pw.Document()
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (_) => [
            pw.Header(
              level: 0,
              child: pw.Text(
                character.nome.trim().isEmpty
                    ? 'Ficha do personagem'
                    : character.nome.trim(),
              ),
            ),
            pw.Text(
              'Nível ${character.nivel} · ${_texto(character.origem, 'Origem não informada')} · ${_texto(character.perfil, 'Perfil não informado')}',
            ),
            pw.SizedBox(height: 12),
            _section('Informações gerais', [
              _fields([
                ('Jogador', character.jogador),
                ('Conceito', character.conceito),
                ('Origem', character.origem),
                ('Perfil', character.perfil),
                ('Nível', character.nivel),
              ]),
            ]),
            _section('Atributos base', [
              _fields([
                ('Força', atributos['forca']),
                ('Agilidade', atributos['agilidade']),
                ('Intelecto', atributos['intelecto']),
                ('Presença', atributos['presenca']),
                ('Vigor', atributos['vigor']),
              ]),
            ]),
            _section('Status e defesa', [
              _fields([
                ('Vida', '${character.vidaAtual} / ${character.vidaMax}'),
                (
                  'Sanidade',
                  '${character.sanidadeAtual} / ${character.sanidadeMax}',
                ),
                ('Defesa', character.defesaAtual),
                ('Deslocamento', '${derivados.deslocamentoMetros} m'),
                ('Esquiva', derivados.esquiva),
                ('Bloqueio', derivados.bloqueio),
                (
                  'Carga',
                  '${_numero(derivados.cargaAtual)} / ${derivados.cargaMaxEfetiva}',
                ),
              ]),
            ]),
            _section('Perícias treinadas', [
              if (character.pericias
                  .where((item) => item.treinamento != 'Destreinado')
                  .isEmpty)
                _empty()
              else
                _fields([
                  for (final pericia in character.pericias)
                    if (pericia.treinamento != 'Destreinado')
                      (
                        pericia.nome,
                        '${pericia.treinamento} · d${Dice.facesForTraining(pericia.treinamento)}',
                      ),
                ]),
            ]),
            _section(
              'Habilidades',
              _items(
                character.habilidades.map((item) => (item.nome, item.efeito)),
              ),
            ),
            _section(
              'Poderes paranormais',
              _items(
                character.poderes.map(
                  (item) => (item.nome, '${item.elemento}\n${item.efeito}'),
                ),
              ),
            ),
            _section(
              'Rituais',
              _items(
                character.rituais.map(
                  (item) => (
                    item.nome,
                    '${item.classificacao} · ${item.elemento}\n'
                        'Custo: ${item.custo} · Alcance: ${item.alcance} · '
                        'Execução: ${item.execucao}\n${item.efeito}',
                  ),
                ),
              ),
            ),
            _section('Inventário', [
              pw.Text(
                'Carga: ${_numero(derivados.cargaAtual)} / '
                '${derivados.cargaMaxEfetiva}',
              ),
              ..._items(
                character.inventario.map(
                  (item) => (
                    item.nome,
                    'Espaço: ${_numero(item.espaco)}\n${item.descricao}'
                        '${item.maldicoes.isEmpty ? '' : '\nMaldições: ${item.maldicoes.join(', ')}'}',
                  ),
                ),
              ),
            ]),
            _section(
              'Armas',
              _items(
                character.armas.map(
                  (item) => (
                    item.nome,
                    '${item.danoBase} · ${item.tipoDano} · '
                        'Crítico ${item.critico} · Alcance ${item.alcance}\n'
                        'Espaço: ${_numero(item.espaco)}\n'
                        '${item.habilidades}\n'
                        'Modificações: ${item.modificacoes.join(', ')}\n'
                        'Maldições: ${item.maldicoes.join(', ')}',
                  ),
                ),
              ),
            ),
            _section(
              'Proteções',
              _items(
                character.protecoes.map(
                  (item) => (
                    item.nome,
                    'Defesa: ${item.bonusDefesa} · ${item.resistenciaDano}\n'
                        'Espaço: ${_numero(item.espaco)} · ${item.descricao}\n'
                        'Modificações: ${item.modificacoes.join(', ')}\n'
                        'Maldições: ${item.maldicoes.join(', ')}',
                  ),
                ),
              ),
            ),
            _section('Trilha paranormal', [
              _fields([
                ('Exposição alcançada', '${character.exposicaoParanormal}%'),
                ('Afinidade', character.afinidadeElemento),
                ('Crises', character.crisesContador),
              ]),
            ]),
            _section('Descrição e anotações', [
              _fields([
                ('Aparência', character.descAparencia),
                ('Personalidade', character.descPersonalidade),
                ('Histórico', character.descHistorico),
                ('Objetivo', character.descObjetivo),
                ('Anotações', character.descAnotacoes),
              ]),
            ]),
          ],
        ),
      );
    return await documento.save();
  }

  static pw.Widget _section(String title, List<pw.Widget> children) =>
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: double.infinity,
            margin: const pw.EdgeInsets.only(top: 10, bottom: 5),
            padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 7),
            decoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey100,
              border: pw.Border(
                left: pw.BorderSide(color: PdfColors.blueGrey700, width: 3),
              ),
            ),
            child: pw.Text(
              title,
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          ...children,
        ],
      );

  static pw.Widget _fields(List<(String, Object?)> values) => pw.Table(
    columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(2)},
    children: [
      for (final (label, value) in values)
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Text(
                label,
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Text(_texto(value)),
            ),
          ],
        ),
    ],
  );

  static List<pw.Widget> _items(Iterable<(String, String)> items) {
    final lista = items.toList();
    if (lista.isEmpty) return [_empty()];
    return [
      for (final (nome, detalhes) in lista)
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 5),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                nome,
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              if (detalhes.trim().isNotEmpty) pw.Text(detalhes.trim()),
            ],
          ),
        ),
    ];
  }

  static pw.Widget _empty() => pw.Text(
    'Nenhum registro.',
    style: const pw.TextStyle(
      color: PdfColors.grey600,
      fontStyle: pw.FontStyle.italic,
    ),
  );

  static String _texto(Object? value, [String vazio = '-']) =>
      value == null || value.toString().trim().isEmpty
      ? vazio
      : value.toString();

  static String _numero(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}
