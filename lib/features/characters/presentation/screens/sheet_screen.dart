import 'dart:async';

import 'package:app_flutter/app/theme/tokens.dart';
import 'package:app_flutter/features/characters/presentation/sections/abilities/abilities_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/advantages/advantages_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/attributes/attributes_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/combat/combat_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/defense/defense_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/description/description_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/general/general_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/inventory/inventory_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/movement/movement_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/paranormal/paranormal_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/powers/powers_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/resistances/resistances_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/rituals/rituals_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/skills/skills_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/vitals/vitals_section.dart';
import 'package:app_flutter/features/characters/presentation/sections/wounds/wounds_section.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/autosave_controller.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:app_flutter/features/characters/presentation/widgets/save_status.dart';
import 'package:app_flutter/features/characters/presentation/widgets/sheet_section_nav.dart';
import 'package:app_flutter/shared/domain/element.dart';
import 'package:app_flutter/shared/widgets/app_button.dart';
import 'package:app_flutter/shared/widgets/section_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Tela da ficha — réplica do modo edição do web: toolbar, coluna central
/// de seções (máx. 1200px) e sumário lateral flutuante.
class SheetScreen extends ConsumerStatefulWidget {
  /// Cria a tela para a ficha [characterId].
  const SheetScreen({required this.characterId, super.key});

  /// Id da ficha aberta.
  final String characterId;

  @override
  ConsumerState<SheetScreen> createState() => _SheetScreenState();
}

class _SheetScreenState extends ConsumerState<SheetScreen> {
  String _filtro = 'todos';
  final ScrollController _scroll = ScrollController();

  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Flush do autosave quando o app vai para segundo plano (doc §7.1).
    _lifecycleListener = AppLifecycleListener(
      onHide: () {
        unawaited(ref.read(sheetProvider(widget.characterId).notifier).flush());
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _selecionarSecao(String id) {
    setState(() => _filtro = id);
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fichaState = ref.watch(
      sheetProvider(widget.characterId).select(
        (state) => (
          error: state.hasError ? state.error : null,
          affinity: state.hasValue
              ? state.requireValue.afinidadeElemento
              : null,
        ),
      ),
    );
    final status = ref.watch(autosaveControllerProvider(widget.characterId));

    if (fichaState.error != null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Text(
            'Ficha não encontrada: ${fichaState.error}',
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      );
    }

    final affinity = fichaState.affinity;
    if (affinity == null) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // Afinidade recolore o tema, como `mudarAfinidadeTema` no web.
    final primary =
        normalizeElement(affinity)?.primaryColor ?? AppColors.primary;
    final base = Theme.of(context);
    final themed = primary == AppColors.primary
        ? base
        : base.copyWith(
            colorScheme: base.colorScheme.copyWith(primary: primary),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: base.elevatedButtonTheme.style!.copyWith(
                backgroundColor: WidgetStateProperty.all(primary),
              ),
            ),
          );
    final sections = <({String id, Widget Function() build})>[
      (
        id: 'sec-geral',
        build: () => GeneralSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-atributos',
        build: () => AttributesSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-ferimentos',
        build: () => WoundsSection(characterId: widget.characterId),
      ),
      (
        id: 'todos',
        build: () => VitalsSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-defesa-prot',
        build: () => DefenseSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-deslocamento',
        build: () => MovementSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-vantagens',
        build: () => AdvantagesSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-resistencias',
        build: () => ResistancesSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-pericias',
        build: () => SkillsSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-combate',
        build: () => CombatSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-habilidades',
        build: () => AbilitiesSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-rituais',
        build: () => RitualsSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-poderes',
        build: () => PowersSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-inventario',
        build: () => InventorySection(characterId: widget.characterId),
      ),
      (
        id: 'sec-trilha',
        build: () => ParanormalSection(characterId: widget.characterId),
      ),
      (
        id: 'sec-historico',
        build: () => DescriptionSection(characterId: widget.characterId),
      ),
    ];
    final visibleSections = sections
        .where((section) => _filtro == 'todos' || section.id == _filtro)
        .toList(growable: false);

    return Theme(
      data: themed,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: Stack(
          children: [
            // ---------- Coluna central ----------
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Scrollbar(
                  controller: _scroll,
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(AppSpacing.page),
                    itemCount: visibleSections.length + 3,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return SectionCard(
                          child: Row(
                            children: [
                              const Spacer(),
                              Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: SaveStatusView(status: status),
                              ),
                              AppButton(
                                label: 'Minhas fichas',
                                onPressed: _voltarDashboard,
                              ),
                            ],
                          ),
                        );
                      }
                      if (index == 1) {
                        return const SizedBox(height: AppSpacing.sectionGap);
                      }

                      final sectionIndex = index - 2;
                      if (sectionIndex == visibleSections.length) {
                        return const SizedBox(height: 80);
                      }

                      final section = visibleSections[sectionIndex];
                      return Padding(
                        key: ValueKey(section.id),
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.sectionGap,
                        ),
                        child: section.build(),
                      );
                    },
                  ),
                ),
              ),
            ),
            // ---------- Sumário lateral flutuante ----------
            Positioned(
              top: 20,
              left: 20,
              child: SheetSectionNav(
                activeId: _filtro,
                onSelect: _selecionarSecao,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _voltarDashboard() async {
    await ref.read(sheetProvider(widget.characterId).notifier).flush();
    if (mounted) {
      context.go('/');
    }
  }
}
