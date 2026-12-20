import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/app/theme/tokens.dart';
import 'package:app_flutter/features/catalog/catalog.dart';
import 'package:app_flutter/features/catalog/presentation/pickers/catalog_picker_shell.dart';
import 'package:app_flutter/shared/widgets/app_button.dart';
import 'package:app_flutter/shared/widgets/app_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Modal "Adicionar Arma": filtros do web (proficiência, tipo, busca),
/// lista do catálogo e formulário de criação manual.
class WeaponPicker extends ConsumerStatefulWidget {
  /// Cria o picker.
  const WeaponPicker({required this.onSelect, super.key});

  /// Recebe a arma escolhida/criada.
  final ValueChanged<Weapon> onSelect;

  @override
  ConsumerState<WeaponPicker> createState() => _WeaponPickerState();
}

class _WeaponPickerState extends ConsumerState<WeaponPicker> {
  String _proficiencia = '';
  String _tipo = '';
  String _busca = '';
  final Set<String> _modificacoesSelecionadas = <String>{};

  @override
  Widget build(BuildContext context) {
    final catalogo = ref.watch(armasCatalogoProvider);
    final modificacoes = ref.watch(modificacoesArmasProvider);
    final maldicoes = ref.watch(maldicoesArmasProvider);

    return catalogo.when(
      loading: () => const EmptyCatalogMessage(mensagem: 'Carregando armas...'),
      error: (_, stack) =>
          const EmptyCatalogMessage(mensagem: 'Erro ao carregar o catálogo.'),
      data: (armas) {
        final filtradas = armas.where((arma) {
          if (_proficiencia.isNotEmpty && arma.proficiencia != _proficiencia) {
            return false;
          }
          if (_tipo.isNotEmpty &&
              !arma.tipo.toLowerCase().contains(_tipo.toLowerCase())) {
            return false;
          }
          if (_busca.isNotEmpty &&
              !arma.nome.toLowerCase().contains(_busca.toLowerCase())) {
            return false;
          }
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilterChipsRow(
              options: const ['', 'Simples', 'Tática', 'Pesada'],
              selected: _proficiencia,
              onSelect: (value) => setState(() => _proficiencia = value),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FieldLabel(
                    label: 'Filtrar por tipo',
                    child: AppDropdown(
                      value: _tipo,
                      items: const [
                        ('', 'Todos os tipos'),
                        ('corpo a corpo', 'Corpo a Corpo'),
                        ('arremesso', 'Arremesso'),
                        ('disparo', 'Disparo'),
                        ('fogo', 'Fogo'),
                      ],
                      onChanged: (value) =>
                          setState(() => _tipo = value.toLowerCase()),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: FieldLabel(
                    label: 'Buscar',
                    child: BoundTextField(
                      value: _busca,
                      hint: 'Buscar por nome...',
                      onChanged: (value) => setState(() => _busca = value),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            CatalogListArea(
              children: [
                if (filtradas.isEmpty)
                  const EmptyCatalogMessage(
                    mensagem: 'Nenhuma arma encontrada.',
                  )
                else
                  for (final arma in filtradas)
                    CatalogResultRow(
                      title: arma.nome,
                      subtitle:
                          '${arma.proficiencia} · ${arma.tipo} · ${arma.empunhadura}',
                      details: [
                        'Dano: ${arma.danoBase}',
                        'Crítico: ${arma.critico}',
                        'Espaço: ${arma.espaco.toInt()}',
                        _modificacoesSelecionadas.isEmpty
                            ? 'Sem modificações'
                            : 'Com modificações (${_modificacoesSelecionadas.length})',
                      ],
                      description: arma.habilidades.isEmpty
                          ? null
                          : arma.habilidades,
                      onSelect: () => widget.onSelect(
                        arma.copyWith(
                          personalizada: false,
                          modificacoes: _modificacoesSelecionadas.toList(
                            growable: false,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
            const SizedBox(height: 10),
            modificacoes.when(
              loading: () => const Text(
                'Carregando modificações...',
                style: TextStyle(color: AppColors.textMuted),
              ),
              error: (_, stack) => const Text(
                'Não foi possível carregar as modificações.',
                style: TextStyle(color: AppColors.warnText),
              ),
              data: (modificacoesArma) => _WeaponModificationSelector(
                modificacoes: modificacoesArma
                    .map((modificacao) => modificacao.nome)
                    .toList(growable: false),
                selecionadas: _modificacoesSelecionadas,
                onChanged: (nome, selecionada) => setState(() {
                  if (selecionada) {
                    _modificacoesSelecionadas.add(nome);
                  } else {
                    _modificacoesSelecionadas.remove(nome);
                  }
                }),
              ),
            ),
            const Divider(
              color: AppColors.cardBorder,
              height: 32,
              thickness: 1,
            ),
            const Text(
              'Criar Nova Arma (só nesta ficha)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            WeaponForm(
              modificacoes: modificacoes.maybeWhen(
                data: (lista) => lista,
                orElse: () => const <CatalogModification>[],
              ),
              maldicoes: maldicoes.maybeWhen(
                data: (lista) => lista,
                orElse: () => const <CatalogCurse>[],
              ),
              onSave: (arma) => widget.onSelect(
                arma.copyWith(
                  personalizada: true,
                  modificacoes: arma.modificacoes,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Formulário de arma manual ("Criar Nova Arma (só nesta ficha)").
class WeaponForm extends StatefulWidget {
  /// Cria o formulário.
  const WeaponForm({
    required this.onSave,
    this.initial,
    this.modificacoes = const [],
    this.maldicoes = const [],
    super.key,
  });

  /// Arma inicial (edição).
  final Weapon? initial;

  /// Modificações disponíveis no catálogo.
  final List<CatalogModification>? modificacoes;

  /// Maldições disponíveis no catálogo.
  final List<CatalogCurse> maldicoes;

  /// Salvar (não fecha o modal — quem chama decide).
  final ValueChanged<Weapon> onSave;

  @override
  State<WeaponForm> createState() => _WeaponFormState();
}

class _WeaponFormState extends State<WeaponForm> {
  late final Map<String, TextEditingController> _text;
  late String _proficiencia;
  late String _tipo;
  late String _empunhadura;
  late int _espaco;
  late final Set<String> _modificacoesSelecionadas;
  late final Set<String> _maldicoesSelecionadas;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _modificacoesSelecionadas = {...initial?.modificacoes ?? const <String>[]};
    _maldicoesSelecionadas = {...initial?.maldicoes ?? const <String>[]};
    _text = {
      'nome': TextEditingController(text: initial?.nome ?? ''),
      'dano': TextEditingController(text: initial?.danoBase ?? ''),
      'critico': TextEditingController(text: initial?.critico ?? 'x2'),
      'tipo_dano': TextEditingController(text: initial?.tipoDano ?? ''),
      'alcance': TextEditingController(text: initial?.alcance ?? ''),
      'habilidades': TextEditingController(text: initial?.habilidades ?? ''),
    };
    _proficiencia = initial?.proficiencia ?? 'Simples';
    _tipo = initial?.tipo ?? 'Corpo a Corpo';
    _empunhadura = initial?.empunhadura ?? 'Uma Mão';
    _espaco = initial?.espaco.toInt() ?? 1;
  }

  @override
  Widget build(BuildContext context) {
    Widget field(String label, String key, {String? hint}) => Expanded(
      child: FieldLabel(
        label: label,
        child: TextField(
          controller: _text[key],
          style: const TextStyle(color: Colors.white, fontSize: 15.2),
          decoration: InputDecoration(hintText: hint),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            field('Nome', 'nome', hint: 'Ex: Lâmina Voraz'),
            const SizedBox(width: 15),
            Expanded(
              child: FieldLabel(
                label: 'Proficiência',
                child: AppDropdown(
                  value: _proficiencia,
                  items: const [
                    ('Simples', 'Simples'),
                    ('Tática', 'Tática'),
                    ('Pesada', 'Pesada'),
                    ('Exótica', 'Exótica'),
                    ('Nenhuma', 'Nenhuma'),
                  ],
                  onChanged: (value) => setState(() => _proficiencia = value),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: FieldLabel(
                label: 'Tipo',
                child: AppDropdown(
                  value: _tipo,
                  items: const [
                    ('Corpo a Corpo', 'Corpo a Corpo'),
                    ('Arremesso', 'Arremesso'),
                    ('Disparo', 'Disparo'),
                    ('Fogo', 'Fogo'),
                  ],
                  onChanged: (value) => setState(() => _tipo = value),
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: FieldLabel(
                label: 'Empunhadura',
                child: AppDropdown(
                  value: _empunhadura,
                  items: const [
                    ('Uma Mão', 'Uma Mão'),
                    ('Duas Mãos', 'Duas Mãos'),
                  ],
                  onChanged: (value) => setState(() => _empunhadura = value),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            field('Dano Base', 'dano', hint: 'Ex: 1d6'),
            const SizedBox(width: 15),
            field('Crítico', 'critico', hint: 'Ex: x2'),
            const SizedBox(width: 15),
            field('Tipo de Dano', 'tipo_dano', hint: 'Ex: Corte'),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            field('Alcance', 'alcance', hint: 'Ex: Curto (6m)'),
            const SizedBox(width: 15),
            FieldLabel(
              label: 'Espaço (carga)',
              child: BoundNumberField(
                value: _espaco,
                width: 80,
                onChanged: (value) => setState(() => _espaco = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        const Text(
          'Habilidades / Descrição',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13.6),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: _text['habilidades'],
          minLines: 2,
          maxLines: 4,
          style: const TextStyle(color: Colors.white, fontSize: 12.8),
        ),
        const SizedBox(height: 15),
        _WeaponModificationSelector(
          modificacoes: (widget.modificacoes ?? const <CatalogModification>[])
              .map((modificacao) => modificacao.nome)
              .toList(growable: false),
          selecionadas: _modificacoesSelecionadas,
          onChanged: (nome, selecionada) => setState(() {
            if (selecionada) {
              _modificacoesSelecionadas.add(nome);
            } else {
              _modificacoesSelecionadas.remove(nome);
            }
          }),
        ),
        const SizedBox(height: 15),
        const Text(
          'Maldições',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13.6),
        ),
        const SizedBox(height: 6),
        if (widget.maldicoes.isEmpty)
          const Text(
            'Nenhuma maldição disponível.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.8),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final maldicao in widget.maldicoes)
                WebCheckbox(
                  value: _maldicoesSelecionadas.contains(maldicao.nome),
                  label: maldicao.nome,
                  labelStyle: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12.8,
                  ),
                  onChanged: (selecionada) => setState(() {
                    if (selecionada) {
                      _maldicoesSelecionadas.add(maldicao.nome);
                    } else {
                      _maldicoesSelecionadas.remove(maldicao.nome);
                    }
                  }),
                ),
            ],
          ),
        const SizedBox(height: 15),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(
              label: 'Salvar Arma no Inventário',
              onPressed: () {
                widget.onSave(
                  Weapon(
                    nome: _text['nome']!.text.trim(),
                    proficiencia: _proficiencia,
                    tipo: _tipo,
                    empunhadura: _empunhadura,
                    danoBase: _text['dano']!.text.trim(),
                    critico: _text['critico']!.text.trim(),
                    tipoDano: _text['tipo_dano']!.text.trim(),
                    alcance: _text['alcance']!.text.trim(),
                    espaco: _espaco.toDouble(),
                    habilidades: _text['habilidades']!.text,
                    modificacoes: _modificacoesSelecionadas.toList(
                      growable: false,
                    ),
                    maldicoes: _maldicoesSelecionadas.toList(growable: false),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _WeaponModificationSelector extends StatelessWidget {
  const _WeaponModificationSelector({
    required this.modificacoes,
    required this.selecionadas,
    required this.onChanged,
  });

  final List<String> modificacoes;
  final Set<String> selecionadas;
  final void Function(String nome, bool selecionada) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Modificações',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13.6),
        ),
        const SizedBox(height: 6),
        if (modificacoes.isEmpty)
          const Text(
            'Nenhuma modificação disponível.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.8),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final nome in modificacoes)
                WebCheckbox(
                  value: selecionadas.contains(nome),
                  label: nome,
                  labelStyle: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12.8,
                  ),
                  onChanged: (selecionada) => onChanged(nome, selecionada),
                ),
            ],
          ),
      ],
    );
  }
}
