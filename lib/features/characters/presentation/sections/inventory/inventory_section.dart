import 'dart:async';

import 'package:app_flutter/app/theme/tokens.dart';
import 'package:app_flutter/features/catalog/catalog.dart'
    show CatalogCurse, CatalogModification, InventoryItem, Protection, Weapon;
import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/catalog/presentation/pickers/inventory_item_picker.dart';
import 'package:app_flutter/features/catalog/presentation/pickers/protection_picker.dart';
import 'package:app_flutter/features/catalog/presentation/pickers/weapon_picker.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/rules/derived.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:app_flutter/shared/widgets/app_button.dart';
import 'package:app_flutter/shared/widgets/app_field.dart';
import 'package:app_flutter/shared/widgets/app_modal.dart';
import 'package:app_flutter/shared/widgets/section_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 13. Inventário — carga, itens genéricos editáveis e linhas readonly
/// de armas (dourado) e proteções (azulado), como no web.
class InventorySection extends ConsumerWidget {
  /// Cria a seção.
  const InventorySection({required this.characterId, super.key});

  /// Id da ficha aberta.
  final String characterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final character = ref.watch(sheetProvider(characterId)).requireValue;
    final vm = ref.read(sheetProvider(characterId).notifier);

    // Calcula carga + bônus de proteções (calcularBonusProtecoes do web).
    final cargaAtual = calculateCurrentLoad(character);
    final debForca = character.atributos
        .firstWhere((a) => a.nome == 'forca')
        .debilitado;
    final cargaMaxEfetiva = debForca
        ? (character.cargaMaxima / 2).floor()
        : character.cargaMaxima;
    final hintCarga = debForca
        ? '(Máx.: $cargaMaxEfetiva [metade por Força])'
        : '(Máx.: $cargaMaxEfetiva)';

    return SectionCard(
      title: 'Inventário',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Carga:',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                cargaAtual % 1 == 0
                    ? '${cargaAtual.toInt()}'
                    : cargaAtual.toStringAsFixed(1),
                style: const TextStyle(color: AppColors.text, fontSize: 16),
              ),
              const SizedBox(width: 6),
              BoundNumberField(
                value: character.cargaMaxima,
                width: 60,
                onChanged: vm.setCargaMaxima,
              ),
              const SizedBox(width: 8),
              Text(
                hintCarga,
                style: const TextStyle(color: AppColors.warnText, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SmallButton(
                label: '+ Adicionar do Catálogo',
                onPressed: () => unawaited(
                  showAppModal(
                    context: context,
                    title: 'Adicionar item do catálogo',
                    maxWidth: 780,
                    builder: (dialogContext) => InventoryItemPicker(
                      onSelect: (item) {
                        unawaited(
                          vm.addItem(
                            InventoryItem(
                              nome: item.nome,
                              espaco: item.espaco,
                              descricao: item.descricao,
                            ),
                          ),
                        );
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ),
                ),
              ),
              SmallButton(
                label: '+ Novo Item Personalizado',
                onPressed: () =>
                    vm.addItem(const InventoryItem(nome: 'Novo item')),
              ),
              SmallButton(
                label: '+ Adicionar Arma',
                onPressed: () => unawaited(
                  showAppModal(
                    context: context,
                    title: 'Adicionar Arma',
                    maxWidth: 780,
                    builder: (dialogContext) => WeaponPicker(
                      onSelect: (arma) {
                        unawaited(vm.addArma(arma));
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ),
                ),
              ),
              SmallButton(
                label: '+ Adicionar Proteção',
                onPressed: () => unawaited(
                  showAppModal(
                    context: context,
                    title: 'Adicionar Proteção',
                    maxWidth: 780,
                    builder: (dialogContext) => ProtectionPicker(
                      onSelect: (protecao) {
                        unawaited(vm.addProtecao(protecao));
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InventoryTable(character: character, vm: vm),
        ],
      ),
    );
  }
}

class _InventoryTable extends ConsumerWidget {
  const _InventoryTable({required this.character, required this.vm});

  final Character character;
  final SheetViewModel vm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modificacoesArmas = ref
        .watch(modificacoesArmasProvider)
        .maybeWhen(
          data: (lista) => lista,
          orElse: () => const <CatalogModification>[],
        );
    final modificacoesProtecoes = ref
        .watch(modificacoesProtecoesProvider)
        .maybeWhen(
          data: (lista) => lista,
          orElse: () => const <CatalogModification>[],
        );
    final maldicoesArmas = ref
        .watch(maldicoesArmasProvider)
        .maybeWhen(
          data: (lista) => lista,
          orElse: () => const <CatalogCurse>[],
        );
    final maldicoesProtecoes = ref
        .watch(maldicoesProtecoesProvider)
        .maybeWhen(
          data: (lista) => lista,
          orElse: () => const <CatalogCurse>[],
        );
    final maldicoesAcessorios = ref
        .watch(maldicoesAcessoriosProvider)
        .maybeWhen(
          data: (lista) => lista,
          orElse: () => const <CatalogCurse>[],
        );
    final itensCount = character.inventario.length + character.protecoes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (character.armas.isNotEmpty) ...[
          _InventoryGroupTitle(title: 'Armas', count: character.armas.length),
          for (var i = 0; i < character.armas.length; i++) ...[
            _WeaponCard(
              weapon: character.armas[i],
              modificacoesCatalogo: modificacoesArmas,
              maldicoesCatalogo: maldicoesArmas,
              onEdit: () => _editarArma(
                context,
                i,
                character.armas[i],
                modificacoesArmas,
                maldicoesArmas,
              ),
              onRemove: () => _confirmarRemocao(
                context,
                'Remover esta arma do inventário?',
                () => vm.removeArma(i),
              ),
            ),
            if (i < character.armas.length - 1) const SizedBox(height: 8),
          ],
        ],
        if (itensCount > 0) ...[
          SizedBox(height: character.armas.isEmpty ? 0 : 20),
          _InventoryGroupTitle(title: 'Itens', count: itensCount),
          for (var i = 0; i < character.protecoes.length; i++) ...[
            _ProtectionCard(
              protection: character.protecoes[i],
              modificacoesCatalogo: modificacoesProtecoes,
              maldicoesCatalogo: maldicoesProtecoes,
              onEdit: () => _editarProtecao(
                context,
                i,
                character.protecoes[i],
                modificacoesProtecoes,
                maldicoesProtecoes,
              ),
              onRemove: () => _confirmarRemocao(
                context,
                'Remover esta proteção do inventário?',
                () => vm.removeProtecao(i),
              ),
            ),
            if (i < character.protecoes.length - 1 ||
                character.inventario.isNotEmpty)
              const SizedBox(height: 8),
          ],
          for (var i = 0; i < character.inventario.length; i++) ...[
            _ItemCard(
              item: character.inventario[i],
              maldicoesCatalogo: maldicoesAcessorios,
              onEdit: () => _editarItem(
                context,
                i,
                character.inventario[i],
                maldicoesAcessorios,
              ),
              onRemove: () => _confirmarRemocao(
                context,
                'Remover este item do inventário?',
                () => vm.removeItem(i),
              ),
            ),
            if (i < character.inventario.length - 1) const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  void _editarArma(
    BuildContext context,
    int index,
    Weapon arma,
    List<CatalogModification> modificacoes,
    List<CatalogCurse> maldicoes,
  ) {
    unawaited(
      showAppModal(
        context: context,
        title: 'Editar arma',
        maxWidth: 780,
        builder: (dialogContext) => WeaponForm(
          initial: arma,
          modificacoes: modificacoes,
          maldicoes: maldicoes,
          onSave: (editada) {
            unawaited(
              vm.setArma(
                index,
                editada.copyWith(personalizada: arma.personalizada),
              ),
            );
            Navigator.of(dialogContext).pop();
          },
        ),
      ),
    );
  }

  void _editarProtecao(
    BuildContext context,
    int index,
    Protection protecao,
    List<CatalogModification> modificacoes,
    List<CatalogCurse> maldicoes,
  ) {
    unawaited(
      showAppModal(
        context: context,
        title: 'Editar proteção',
        maxWidth: 780,
        builder: (dialogContext) => ProtectionForm(
          initial: protecao,
          modificacoes: modificacoes,
          maldicoes: maldicoes,
          onSave: (editada) {
            unawaited(
              vm.setProtecao(
                index,
                editada.copyWith(
                  tipo: protecao.tipo,
                  empunhadura: protecao.empunhadura,
                  regrasEspeciais: protecao.regrasEspeciais,
                  personalizada: protecao.personalizada,
                ),
              ),
            );
            Navigator.of(dialogContext).pop();
          },
        ),
      ),
    );
  }

  void _editarItem(
    BuildContext context,
    int index,
    InventoryItem item,
    List<CatalogCurse> maldicoes,
  ) {
    unawaited(
      showAppModal(
        context: context,
        title: 'Editar item',
        maxWidth: 520,
        builder: (dialogContext) => _InventoryItemEditor(
          item: item,
          maldicoes: maldicoes,
          onSave: (editado) {
            unawaited(vm.setItem(index, editado));
            Navigator.of(dialogContext).pop();
          },
        ),
      ),
    );
  }

  void _confirmarRemocao(
    BuildContext context,
    String pergunta,
    VoidCallback onConfirm,
  ) {
    unawaited(
      showAppModal(
        context: context,
        title: 'Confirmar',
        maxWidth: 420,
        builder: (dialogContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pergunta,
              style: const TextStyle(color: AppColors.text, fontSize: 15.2),
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                DangerButton(
                  label: 'Cancelar',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: 'Remover',
                  onPressed: () {
                    onConfirm();
                    Navigator.of(dialogContext).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryGroupTitle extends StatelessWidget {
  const _InventoryGroupTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        '$title ($count)',
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _WeaponCard extends StatelessWidget {
  const _WeaponCard({
    required this.weapon,
    required this.modificacoesCatalogo,
    required this.maldicoesCatalogo,
    required this.onEdit,
    required this.onRemove,
  });

  final Weapon weapon;
  final List<CatalogModification> modificacoesCatalogo;
  final List<CatalogCurse> maldicoesCatalogo;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final modificacoesAplicadas = weapon.modificacoes
        .map((nome) {
          for (final modificacao in modificacoesCatalogo) {
            if (modificacao.nome.toLowerCase().trim() ==
                nome.toLowerCase().trim()) {
              return modificacao;
            }
          }
          return null;
        })
        .whereType<CatalogModification>()
        .toList(growable: false);

    return _InventoryCardShell(
      accent: const Color(0xFFFF6268),
      icon: Icons.gps_fixed_rounded,
      title: weapon.nome.isEmpty ? '(sem nome)' : weapon.nome,
      onEdit: onEdit,
      onRemove: onRemove,
      tags: [
        if (weapon.proficiencia.isNotEmpty) weapon.proficiencia,
        'Espaços ${weapon.espaco.toInt()}',
        weapon.modificacoes.isEmpty
            ? 'Sem modificações'
            : 'Com modificações (${weapon.modificacoes.length})',
        weapon.maldicoes.isEmpty
            ? 'Sem maldições'
            : 'Com maldições (${weapon.maldicoes.length})',
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InventoryFacts(
            facts: [
              ('Tipo', weapon.tipo.isEmpty ? '—' : weapon.tipo),
              ('Alcance', weapon.alcance.isEmpty ? '—' : weapon.alcance),
            ],
          ),
          if (weapon.habilidades.isNotEmpty)
            _InventoryDescription(weapon.habilidades),
          if (weapon.modificacoes.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Modificações',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final nome in weapon.modificacoes)
                    Builder(
                      builder: (_) {
                        final catalogada = modificacoesAplicadas
                            .where(
                              (modificacao) =>
                                  modificacao.nome.toLowerCase().trim() ==
                                  nome.toLowerCase().trim(),
                            )
                            .firstOrNull;
                        final descricao = catalogada == null
                            ? ''
                            : catalogada.textoDetalhado;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            descricao.isEmpty ? nome : '$nome: $descricao',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12.8,
                              height: 1.35,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
          if (weapon.maldicoes.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Maldições',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final nome in weapon.maldicoes)
                    Builder(
                      builder: (_) {
                        final catalogada = maldicoesCatalogo
                            .where(
                              (maldicao) =>
                                  maldicao.nome.toLowerCase().trim() ==
                                  nome.toLowerCase().trim(),
                            )
                            .firstOrNull;
                        final descricao = catalogada == null
                            ? ''
                            : catalogada.efeito;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            descricao.isEmpty ? nome : '$nome: $descricao',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12.8,
                              height: 1.35,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
          if (weapon.danoBase.isNotEmpty || weapon.critico.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  if (weapon.danoBase.isNotEmpty)
                    Expanded(
                      child: _WeaponStat(
                        label: weapon.tipoDano.isEmpty
                            ? 'Dano'
                            : weapon.tipoDano,
                        value: weapon.danoBase,
                      ),
                    ),
                  if (weapon.danoBase.isNotEmpty && weapon.critico.isNotEmpty)
                    const SizedBox(width: 6),
                  if (weapon.critico.isNotEmpty)
                    Expanded(
                      child: _WeaponStat(
                        label: 'Crítico',
                        value: weapon.critico,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProtectionCard extends StatelessWidget {
  const _ProtectionCard({
    required this.protection,
    required this.modificacoesCatalogo,
    required this.maldicoesCatalogo,
    required this.onEdit,
    required this.onRemove,
  });

  final Protection protection;
  final List<CatalogModification> modificacoesCatalogo;
  final List<CatalogCurse> maldicoesCatalogo;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (protection.bonusDefesa.isNotEmpty) 'Defesa ${protection.bonusDefesa}',
      if (protection.resistenciaDano.isNotEmpty)
        'RD ${protection.resistenciaDano}',
      if (protection.penalidade.isNotEmpty)
        'Penalidade ${protection.penalidade}',
    ];

    return _InventoryCardShell(
      accent: const Color(0xFF42C9F5),
      icon: Icons.shield_outlined,
      title: protection.nome.isEmpty ? '(sem nome)' : protection.nome,
      onEdit: onEdit,
      onRemove: onRemove,
      tags: [
        protection.tipo,
        'Espaços ${protection.espaco.toInt()}',
        protection.modificacoes.isEmpty
            ? 'Sem modificações'
            : 'Com modificações (${protection.modificacoes.length})',
        protection.maldicoes.isEmpty
            ? 'Sem maldições'
            : 'Com maldições (${protection.maldicoes.length})',
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (protection.descricao.isNotEmpty)
            _InventoryDescription(protection.descricao),
          if (details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Text(
                details.join(' · '),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                ),
              ),
            ),
          if (protection.modificacoes.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Modificações',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final nome in protection.modificacoes)
                    Builder(
                      builder: (_) {
                        final catalogada = modificacoesCatalogo
                            .where(
                              (modificacao) =>
                                  modificacao.nome.toLowerCase().trim() ==
                                  nome.toLowerCase().trim(),
                            )
                            .firstOrNull;
                        final descricao = catalogada == null
                            ? ''
                            : catalogada.textoDetalhado;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            descricao.isEmpty ? nome : '$nome: $descricao',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12.8,
                              height: 1.35,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
          if (protection.maldicoes.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Maldições',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final nome in protection.maldicoes)
                    Builder(
                      builder: (_) {
                        final catalogada = maldicoesCatalogo
                            .where(
                              (maldicao) =>
                                  maldicao.nome.toLowerCase().trim() ==
                                  nome.toLowerCase().trim(),
                            )
                            .firstOrNull;
                        final descricao = catalogada == null
                            ? ''
                            : catalogada.efeito;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            descricao.isEmpty ? nome : '$nome: $descricao',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12.8,
                              height: 1.35,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.maldicoesCatalogo,
    required this.onEdit,
    required this.onRemove,
  });

  final InventoryItem item;
  final List<CatalogCurse> maldicoesCatalogo;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final descricao = _descricaoDoEfeito(item.descricao);

    return _InventoryCardShell(
      accent: const Color(0xFF42C9F5),
      icon: Icons.inventory_2_outlined,
      title: item.nome.isEmpty ? '(sem nome)' : item.nome,
      onEdit: onEdit,
      onRemove: onRemove,
      tags: [
        'Item',
        'Espaços ${item.espaco.toInt()}',
        'Sem modificações',
        item.maldicoes.isEmpty
            ? 'Sem maldições'
            : 'Com maldições (${item.maldicoes.length})',
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (descricao.isNotEmpty)
            _InventoryDescription(descricao, fontSize: 16),
          if (item.maldicoes.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Maldições',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final nome in item.maldicoes)
                    Builder(
                      builder: (_) {
                        final catalogada = maldicoesCatalogo
                            .where(
                              (maldicao) =>
                                  maldicao.nome.toLowerCase().trim() ==
                                  nome.toLowerCase().trim(),
                            )
                            .firstOrNull;
                        final descricao = catalogada == null
                            ? ''
                            : catalogada.efeito;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            descricao.isEmpty ? nome : '$nome: $descricao',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12.8,
                              height: 1.35,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InventoryCardShell extends StatelessWidget {
  const _InventoryCardShell({
    required this.accent,
    required this.icon,
    required this.title,
    required this.tags,
    required this.onEdit,
    required this.onRemove,
    required this.body,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final List<String> tags;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFF6D5382)),
        borderRadius: BorderRadius.circular(AppRadii.box),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppRadii.box),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: accent.withAlpha(25),
                      borderRadius: BorderRadius.circular(AppRadii.box),
                    ),
                    child: Icon(icon, color: accent, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 5,
                            runSpacing: 4,
                            children: [
                              for (final tag in tags) _InventoryTag(tag),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  _InventoryAction(
                    icon: Icons.edit_outlined,
                    label: 'Editar $title',
                    onPressed: onEdit,
                  ),
                  _InventoryAction(
                    icon: Icons.delete_outline,
                    label: 'Remover $title',
                    onPressed: onRemove,
                  ),
                ],
              ),
            ),
            body,
          ],
        ),
      ),
    );
  }
}

class _InventoryTag extends StatelessWidget {
  const _InventoryTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        border: Border.all(color: const Color(0xFF6D5382)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
    );
  }
}

class _InventoryAction extends StatelessWidget {
  const _InventoryAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: AppColors.textMuted, size: 19),
    );
  }
}

class _InventoryFacts extends StatelessWidget {
  const _InventoryFacts({required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.cardBorder),
          bottom: BorderSide(color: AppColors.cardBorder),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < facts.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    facts[i].$1.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    facts[i].$2,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InventoryDescription extends StatelessWidget {
  const _InventoryDescription(this.description, {this.fontSize = 13.5});

  final String description;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Text(
        description,
        style: const TextStyle(
          color: AppColors.textMuted,
          height: 1.45,
        ).copyWith(fontSize: fontSize),
      ),
    );
  }
}

String _descricaoDoEfeito(String descricao) {
  final campos = descricao.split(RegExp(r'\s*\|\s*'));
  final detalhado = campos.any((campo) {
    final separador = campo.indexOf(':');
    if (separador < 0) return false;
    final chave = campo.substring(0, separador).trim().toLowerCase();
    return chave == 'mecanismo' || chave == 'detonação' || chave == 'detonacao';
  });
  if (detalhado) {
    return campos
        .where((campo) {
          final separador = campo.indexOf(':');
          if (separador < 0) return false;
          final chave = campo.substring(0, separador).trim().toLowerCase();
          final valor = campo.substring(separador + 1).trim();
          return chave != 'nome' && chave != 'espaco' && valor.isNotEmpty;
        })
        .join('\n');
  }
  for (final campo in campos) {
    final separador = campo.indexOf(':');
    if (separador >= 0 &&
        campo.substring(0, separador).trim().toLowerCase() == 'efeito') {
      return campo.substring(separador + 1).trim();
    }
  }
  return descricao;
}

class _WeaponStat extends StatelessWidget {
  const _WeaponStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        border: Border.all(color: const Color(0xFF8A4248)),
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFF6268), fontSize: 12),
          ),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFF6268),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryItemEditor extends StatefulWidget {
  const _InventoryItemEditor({
    required this.item,
    required this.maldicoes,
    required this.onSave,
  });

  final InventoryItem item;
  final List<CatalogCurse> maldicoes;
  final ValueChanged<InventoryItem> onSave;

  @override
  State<_InventoryItemEditor> createState() => _InventoryItemEditorState();
}

class _InventoryItemEditorState extends State<_InventoryItemEditor> {
  late final TextEditingController _nome;
  late final TextEditingController _descricao;
  late int _espaco;
  late final Set<String> _maldicoesSelecionadas;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: widget.item.nome);
    _descricao = TextEditingController(text: widget.item.descricao);
    _espaco = widget.item.espaco.toInt();
    _maldicoesSelecionadas = {...widget.item.maldicoes};
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(
          label: 'Nome',
          child: TextField(
            controller: _nome,
            style: const TextStyle(color: AppColors.text),
          ),
        ),
        const SizedBox(height: 12),
        FieldLabel(
          label: 'Espaço (carga)',
          child: BoundNumberField(
            value: _espaco,
            width: 80,
            onChanged: (value) => setState(() => _espaco = value),
          ),
        ),
        const SizedBox(height: 12),
        FieldLabel(
          label: 'Descrição',
          child: TextField(
            controller: _descricao,
            minLines: 2,
            maxLines: 5,
            style: const TextStyle(color: AppColors.text),
          ),
        ),
        const SizedBox(height: 16),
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
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: AppButton(
            label: 'Salvar',
            onPressed: () => widget.onSave(
              widget.item.copyWith(
                nome: _nome.text,
                espaco: _espaco.toDouble(),
                descricao: _descricao.text,
                maldicoes: _maldicoesSelecionadas.toList(growable: false),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Descrição resumida da arma nas linhas do inventário (`_armaDescricao`).
String armaDescricao(Weapon arma) {
  final tipoEmpunhadura =
      'Tipo: ${arma.tipo.isEmpty ? '—' : arma.tipo} | Empunhadura: ${arma.empunhadura.isEmpty ? '—' : arma.empunhadura}';
  final dano =
      'Dano: ${arma.danoBase.isEmpty ? '—' : arma.danoBase} (crítico ${arma.critico.isEmpty ? '—' : arma.critico}, ${arma.tipoDano.isEmpty ? '—' : arma.tipoDano})';
  final partes = [
    'Proficiência: ${arma.proficiencia.isEmpty ? '—' : arma.proficiencia}',
    tipoEmpunhadura,
    dano,
    'Alcance: ${arma.alcance.isEmpty ? '—' : arma.alcance}',
  ];
  if (arma.habilidades.isNotEmpty) {
    partes.add(arma.habilidades);
  }
  return partes.join('\n').replaceAll('\n', ' | ');
}

/// Descrição resumida da proteção nas linhas do inventário
/// (`_protecaoDescricao`).
String protecaoDescricao(Protection protecao) {
  final partes = [
    'Bônus de Defesa: ${protecao.bonusDefesa.isEmpty ? '—' : protecao.bonusDefesa}',
    'RD: ${protecao.resistenciaDano.isEmpty ? '—' : protecao.resistenciaDano}',
    'Penalidade: ${protecao.penalidade.isEmpty ? 'Nenhuma' : protecao.penalidade}',
    if (protecao.empunhadura.isNotEmpty) 'Empunhadura: ${protecao.empunhadura}',
    if (protecao.regrasEspeciais.isNotEmpty) protecao.regrasEspeciais,
    if (protecao.descricao.isNotEmpty) protecao.descricao,
  ];
  return partes.join(' | ');
}
