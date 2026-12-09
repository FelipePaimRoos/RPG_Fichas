import 'package:app_flutter/app/theme/tokens.dart';
import 'package:app_flutter/features/characters/domain/character_summary.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/characters_view_model.dart';
import 'package:app_flutter/features/characters/presentation/widgets/character_card.dart';
import 'package:app_flutter/shared/widgets/app_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Tela "Minhas fichas" — réplica do dashboard do web:
/// card central de 900px com criação e lista de fichas.
class CharactersScreen extends ConsumerStatefulWidget {
  /// Cria a tela.
  const CharactersScreen({super.key});

  @override
  ConsumerState<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends ConsumerState<CharactersScreen> {
  final TextEditingController _nomeController = TextEditingController();
  String _mensagem = '';

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(charactersProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: Container(
            width: 900,
            margin: const EdgeInsets.symmetric(vertical: 30),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.cardBorder),
              borderRadius: BorderRadius.circular(AppRadii.dashboard),
              boxShadow: AppRadii.dashboardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Minhas fichas',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Armazenadas neste dispositivo',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Fichas guardadas somente neste dispositivo. Exporte um '
                  'arquivo JSON para transferir ou criar uma cópia de '
                  'segurança.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                // Formulário de nova ficha
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nomeController,
                        maxLength: 120,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.2,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Nome do novo personagem (opcional)',
                        ),
                        onSubmitted: (_) => _criarFicha(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    AppButton(label: 'Criar ficha', onPressed: _criarFicha),
                    const SizedBox(width: 8),
                    AppButton(
                      label: 'Ficha rápida',
                      onPressed: _criarFichaRapida,
                    ),
                  ],
                ),
                // Mensagem de status (min-height 1.5em)
                Container(
                  height: 24,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _mensagem,
                    style: const TextStyle(
                      color: Color(0xFFFF9A9A),
                      fontSize: 16,
                    ),
                  ),
                ),
                // Lista
                lista.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  error: (error, _) => Text(
                    'Não foi possível carregar suas fichas: $error',
                    style: const TextStyle(
                      color: Color(0xFFFF9A9A),
                      fontSize: 16,
                    ),
                  ),
                  data: (fichas) {
                    if (fichas.isEmpty) {
                      return const Text(
                        'Você ainda não tem fichas. Crie uma para começar.',
                        style: TextStyle(
                          color: Color(0xFFFF9A9A),
                          fontSize: 16,
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final ficha in fichas)
                          CharacterCard(
                            character: ficha,
                            onOpen: () => context.push('/ficha/${ficha.id}'),
                            onExport: () => _exportar(ficha),
                            onExportPdf: () => _exportarPdf(ficha),
                            onDelete: () => _excluir(ficha),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _criarFicha() async {
    final vm = ref.read(charactersProvider.notifier);
    try {
      final id = await vm.createCharacter(_nomeController.text);
      _nomeController.clear();
      if (mounted) {
        await context.push('/ficha/$id');
      }
    } on Exception catch (error) {
      setState(() => _mensagem = '$error');
    }
  }

  Future<void> _exportar(CharacterSummary ficha) async {
    try {
      final caminho = await ref
          .read(charactersProvider.notifier)
          .exportCharacter(ficha.id);
      setState(() {
        _mensagem = caminho == null
            ? ''
            : 'Ficha "${ficha.displayName}" exportada.';
      });
    } on Exception catch (error) {
      setState(() => _mensagem = '$error');
    }
  }

  Future<void> _exportarPdf(CharacterSummary ficha) async {
    try {
      final caminho = await ref
          .read(charactersProvider.notifier)
          .exportCharacterPdf(ficha.id);
      if (mounted) {
        setState(() {
          _mensagem = caminho == null
              ? ''
              : 'PDF da ficha "${ficha.displayName}" exportado.';
        });
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _mensagem = '$error');
    }
  }

  Future<void> _criarFichaRapida() async {
    final controller = TextEditingController(text: '1');
    var erro = '';
    final nivel = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          title: const Text('Criar ficha rápida'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Informe o nível da ficha (1 a 20).'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Nível',
                  errorText: erro.isEmpty ? null : erro,
                ),
                onSubmitted: (value) {
                  final parsed = int.tryParse(value);
                  if (parsed == null || parsed < 1 || parsed > 20) {
                    setDialogState(
                      () => erro = 'Informe um nível inteiro entre 1 e 20.',
                    );
                  } else {
                    Navigator.of(dialogContext).pop(parsed);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final parsed = int.tryParse(controller.text);
                if (parsed == null || parsed < 1 || parsed > 20) {
                  setDialogState(
                    () => erro = 'Informe um nível inteiro entre 1 e 20.',
                  );
                } else {
                  Navigator.of(dialogContext).pop(parsed);
                }
              },
              child: const Text('Gerar ficha'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (nivel == null || !mounted) return;

    try {
      setState(() => _mensagem = 'Sorteando e validando a ficha...');
      final id = await ref
          .read(charactersProvider.notifier)
          .createQuickCharacter(nivel);
      if (mounted) {
        setState(() => _mensagem = '');
        await context.push('/ficha/$id');
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _mensagem = 'Não foi possível gerar a ficha: $error');
      }
    }
  }

  Future<void> _excluir(CharacterSummary ficha) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Excluir ficha'),
        content: Text(
          'Excluir a ficha "${ficha.displayName}"? Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmado ?? false) {
      await ref.read(charactersProvider.notifier).deleteCharacter(ficha.id);
    }
  }
}
