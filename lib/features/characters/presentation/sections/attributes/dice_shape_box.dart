import 'dart:math' as math;

import 'package:app_flutter/app/theme/tokens.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Formas dos dados de atributo — portagem dos `clip-path` do web
/// (`.d4`, `.d6`, `.d8`, `.d10`, `.d12`, `.d20`, `.d-none`).
enum DiceShape { d4, d6, d8, d10, d12, d20, none }

/// Controle de atributo sem cartão interno, com dado e DT.
class DiceShapeBox extends StatefulWidget {
  /// Cria a caixa do dado.
  const DiceShapeBox({
    required this.shape,
    required this.value,
    required this.dt,
    required this.onChanged,
    required this.label,
    super.key,
  });

  /// Forma do dado conforme o valor.
  final DiceShape shape;

  /// Valor do atributo.
  final int value;

  /// DT calculada (5 + valor + nível).
  final int dt;

  /// Alteração do valor.
  final ValueChanged<int> onChanged;

  /// Rótulo do atributo.
  final String label;

  @override
  State<DiceShapeBox> createState() => _DiceShapeBoxState();
}

class _DiceShapeBoxState extends State<DiceShapeBox> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.value}');
    _focusNode.addListener(_syncController);
  }

  @override
  void didUpdateWidget(covariant DiceShapeBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      _syncController();
    }
  }

  void _syncController() {
    if (_focusNode.hasFocus || _controller.text == '${widget.value}') {
      return;
    }
    final text = '${widget.value}';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_syncController)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 140;
        final diceSize = compact ? 48.0 : 65.0;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.label,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 13.6 : 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(
              width: diceSize,
              height: diceSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _DiceShapePainter(widget.shape),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(compact ? 5 : 8),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[0-9]')),
                      ],
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 20 : 25.6,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        isCollapsed: true,
                      ),
                      onChanged: (text) {
                        final parsed = int.tryParse(text);
                        if (parsed != null && parsed >= 1) {
                          widget.onChanged(parsed);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: compact ? 2 : 6),
            Text(
              'DT: ${widget.dt}',
              style: const TextStyle(color: Color(0xFF888888), fontSize: 12),
            ),
          ],
        );
      },
    );
  }
}

class _DiceShapePainter extends CustomPainter {
  const _DiceShapePainter(this.shape);

  final DiceShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.primary;
    final w = size.width;
    final h = size.height;

    switch (shape) {
      case DiceShape.d4:
        canvas.drawPath(
          _path(size, [
            const Offset(0.50, 0.05),
            const Offset(0.05, 0.95),
            const Offset(0.95, 0.95),
          ]),
          paint,
        );
      case DiceShape.d6:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.10, h * 0.10, w * 0.80, h * 0.80),
            const Radius.circular(8),
          ),
          paint,
        );
      case DiceShape.d8:
        canvas.drawPath(
          _path(size, [
            const Offset(0.50, 0),
            const Offset(1, 0.50),
            const Offset(0.50, 1),
            const Offset(0, 0.50),
          ]),
          paint,
        );
      case DiceShape.d10:
        canvas.drawPath(
          _path(size, [
            const Offset(0.50, 0),
            const Offset(1, 0.35),
            const Offset(0.50, 1),
            const Offset(0, 0.35),
          ]),
          paint,
        );
      case DiceShape.d12:
        canvas.drawPath(
          _path(size, [
            const Offset(0.50, 0),
            const Offset(1, 0.38),
            const Offset(0.81, 1),
            const Offset(0.19, 1),
            const Offset(0, 0.38),
          ]),
          paint,
        );
      case DiceShape.d20:
        canvas.drawPath(
          _path(size, [
            const Offset(0.50, 0),
            const Offset(0.95, 0.25),
            const Offset(0.95, 0.75),
            const Offset(0.50, 1),
            const Offset(0.05, 0.75),
            const Offset(0.05, 0.25),
          ]),
          paint,
        );
      case DiceShape.none:
        canvas.drawCircle(
          Offset(w / 2, h / 2),
          math.min(w, h) * 0.40,
          Paint()..color = const Color(0xFF444444),
        );
    }
  }

  Path _path(Size size, List<Offset> fractions) {
    final path = Path();
    for (var i = 0; i < fractions.length; i++) {
      final point = Offset(
        fractions[i].dx * size.width,
        fractions[i].dy * size.height,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(_DiceShapePainter oldDelegate) =>
      oldDelegate.shape != shape;
}

/// Converte o valor do atributo na forma do dado (para o painter).
DiceShape diceShapeForValue(int value) => switch (value) {
  1 => DiceShape.d4,
  2 => DiceShape.d6,
  3 => DiceShape.d8,
  4 => DiceShape.d10,
  5 => DiceShape.d12,
  >= 6 => DiceShape.d20,
  _ => DiceShape.none,
};
