import 'dart:async';

import 'package:app_flutter/app/theme/tokens.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/rules/progression.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:app_flutter/shared/domain/element.dart';
import 'package:app_flutter/shared/widgets/app_field.dart';
import 'package:app_flutter/shared/widgets/section_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 14. Trilha do Paranormal — NEX, botões de 5% a 99%, afinidade e crise.
class ParanormalSection extends ConsumerStatefulWidget {
  /// Cria a seção.
  const ParanormalSection({required this.characterId, super.key});

  /// Id da ficha aberta.
  final String characterId;

  @override
  ConsumerState<ParanormalSection> createState() => _ParanormalSectionState();
}

class _ParanormalSectionState extends ConsumerState<ParanormalSection> {
  String? _ultimoResultado;
  int? _exposicaoTemporaria;

  @override
  Widget build(BuildContext context) {
    final character = ref.watch(sheetProvider(widget.characterId)).requireValue;
    final vm = ref.read(sheetProvider(widget.characterId).notifier);

    const niveis = ProgressionRules.niveisParanormal;
    final indexAtual = niveis
        .indexOf(character.exposicaoParanormal)
        .clamp(0, niveis.length - 1);
    final indexExibido = _exposicaoTemporaria ?? indexAtual;
    final dadoAtual =
        ProgressionRules.dadoParanormalSeq[character.dadoParanormalIdx.clamp(
          0,
          ProgressionRules.dadoParanormalSeq.length - 1,
        )];
    final afinidadeAberta = niveis[indexExibido] >= 50;

    return SectionCard(
      title: 'Trilha do Paranormal',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Nível de Exposição Paranormal: ',
                  style: const TextStyle(
                    color: AppColors.accentCyan,
                    fontSize: 14.4,
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    TextSpan(
                      text: '${niveis[indexExibido]}%',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const Text(
                '5%–99%',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.8),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: AppColors.accentCyan,
              inactiveTrackColor: AppColors.trilhaOff,
              thumbColor: AppColors.accentCyan,
              overlayColor: AppColors.accentCyan.withAlpha(24),
            ),
            child: Slider(
              value: indexExibido.toDouble(),
              min: 0,
              max: (niveis.length - 1).toDouble(),
              divisions: niveis.length - 1,
              label: '${niveis[indexExibido]}%',
              onChanged: (value) {
                setState(() => _exposicaoTemporaria = value.round());
              },
              onChangeEnd: (value) {
                final novoIndex = value.round();
                setState(() => _exposicaoTemporaria = null);
                if (novoIndex != indexAtual) {
                  unawaited(vm.setExposicao(novoIndex));
                }
              },
            ),
          ),
          // ---------- Afinidade ----------
          if (afinidadeAberta) ...[
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 560;
                final picker = FieldLabel(
                  label: 'Escolha seu Elemento de Afinidade:',
                  child: AppDropdown(
                    value: character.afinidadeElemento,
                    items: const [
                      ('', '(Nenhuma / Padrão)'),
                      ('sangue', 'Sangue'),
                      ('morte', 'Morte'),
                      ('energia', 'Energia'),
                      ('conhecimento', 'Conhecimento'),
                    ],
                    onChanged: vm.setAfinidade,
                  ),
                );
                final description = _AfinidadeDescription(
                  elemento: character.afinidadeElemento,
                );
                return Container(
                  padding: EdgeInsets.all(compact ? 8 : 12),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg,
                    border: Border.all(color: AppColors.cardBorder),
                    borderRadius: BorderRadius.circular(AppRadii.box),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Afinidade Paranormal (≥ 50%)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Desbloqueado!',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (compact) ...[
                        picker,
                        const SizedBox(height: 8),
                        description,
                      ] else
                        Row(
                          children: [
                            Expanded(child: picker),
                            const SizedBox(width: 10),
                            Expanded(flex: 2, child: description),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
          // ---------- Crise ----------
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              final derrotaButton = ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 30),
                  textStyle: const TextStyle(fontSize: 12.8),
                ),
                onPressed: () {
                  _ultimoResultado = _derrotaTexto(character, dadoAtual);
                  unawaited(vm.registrarCrise(vitoria: false));
                },
                child: Text(
                  compact ? 'Derrota' : 'Derrota (+5% & Resetar d4)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              final vitoriaButton = ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.victory,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 30),
                  textStyle: const TextStyle(fontSize: 12.8),
                ),
                onPressed: () {
                  _ultimoResultado = _vitoriaTexto(character, dadoAtual);
                  unawaited(vm.registrarCrise(vitoria: true));
                },
                child: Text(
                  compact ? 'Vitória' : 'Vitória (+1 Passo no Dado)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              final historico = Text(
                'Histórico de Crises / Testes: ${character.crisesContador}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13.6,
                ),
              );
              return Container(
                padding: EdgeInsets.all(compact ? 8 : 12),
                decoration: BoxDecoration(
                  color: AppColors.inputBg,
                  border: Border.all(color: AppColors.cardBorder),
                  borderRadius: BorderRadius.circular(AppRadii.box),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const Text(
                          'Rolagem contra o Paranormal (Em Crise)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Dado Atual:',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13.6,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.input,
                                ),
                              ),
                              child: Text(
                                dadoAtual,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.6,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (compact) ...[
                      historico,
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: derrotaButton),
                          const SizedBox(width: 8),
                          Expanded(child: vitoriaButton),
                        ],
                      ),
                    ] else
                      Row(
                        children: [
                          historico,
                          const Spacer(),
                          derrotaButton,
                          const SizedBox(width: 8),
                          vitoriaButton,
                        ],
                      ),
                    const SizedBox(height: 10),
                    _CriseResultado(resultado: _ultimoResultado),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  String _vitoriaTexto(Character character, String dadoAtual) {
    final novoIndex = (character.dadoParanormalIdx + 1).clamp(
      0,
      ProgressionRules.dadoParanormalSeq.length - 1,
    );
    final novoDado = ProgressionRules.dadoParanormalSeq[novoIndex];
    return 'Vitória no teste com $dadoAtual! O dado avançou para $novoDado.';
  }

  String _derrotaTexto(Character character, String dadoAtual) {
    final novaExposicao = (character.exposicaoParanormal + 5).clamp(5, 99);
    return 'Derrota contra o Paranormal com $dadoAtual. A exposição subiu '
        'para $novaExposicao% e o dado resetou para d4!';
  }
}

class _AfinidadeDescription extends StatelessWidget {
  const _AfinidadeDescription({required this.elemento});

  final String elemento;

  @override
  Widget build(BuildContext context) {
    final element = normalizeElement(elemento);
    final texto = switch (element) {
      ElementId.sangue =>
        '<b>Afinidade com Sangue:</b> Sua sintonia é marcada pelo vermelho '
            'vivo da carne e da paixão visceral.',
      ElementId.morte =>
        '<b>Afinidade com Morte:</b> Sua sintonia é marcada pelo silêncio '
            'gélido e pelo cinza da entropia.',
      ElementId.energia =>
        '<b>Afinidade com Energia:</b> Sua sintonia vibra com o caos '
            'colorido e imprevisível das descargas paranormais.',
      ElementId.conhecimento =>
        '<b>Afinidade com Conhecimento:</b> Sua sintonia brilha com o '
            'fulgor dourado da verdade absoluta e ocultada.',
      null =>
        'Ao atingir 50% ou mais de exposição, você pode escolher uma '
            'afinidade elemental para sintonizar a sua ficha.',
    };
    // Remove as marcações <b> — Flutter Text não interpreta HTML.
    final plain = texto.replaceAll('<b>', '').replaceAll('</b>', '');
    return Text(
      plain,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 12.8,
        height: 1.4,
      ),
    );
  }
}

class _CriseResultado extends StatelessWidget {
  const _CriseResultado({required this.resultado});

  final String? resultado;

  @override
  Widget build(BuildContext context) {
    if (resultado == null) {
      return const Text(
        'Nenhum teste realizado nesta crise.',
        style: TextStyle(
          color: AppColors.textMuted,
          fontSize: 13.6,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    final vitoria = resultado!.startsWith('Vitória');
    return Text(
      resultado!,
      style: TextStyle(
        color: vitoria ? AppColors.good : AppColors.warnText,
        fontSize: 13.6,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}
