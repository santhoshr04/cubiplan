import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/cubiplan_models.dart';

class CubiLayoutPainter extends CustomPainter {
  CubiLayoutPainter({required this.room, required this.scheme});

  final CubiRoom room;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final padding = math.min(size.width, size.height) * .08;
    final available = Size(size.width - padding * 2, size.height - padding * 2);
    final scale = math.min(
      available.width / math.max(room.widthFeet, 1),
      available.height / math.max(room.heightFeet, 1),
    );
    final layoutSize = Size(room.widthFeet * scale, room.heightFeet * scale);
    final origin = Offset(
      (size.width - layoutSize.width) / 2,
      (size.height - layoutSize.height) / 2,
    );
    final outer = origin & layoutSize;

    final board = Paint()
      ..color = scheme.surfaceContainerHighest
      ..style = PaintingStyle.fill;
    final line = Paint()
      ..color = scheme.primary
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, const Radius.circular(8)),
      board,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, const Radius.circular(8)),
      line,
    );

    final divisions = room.divisions;
    if (divisions.isEmpty) {
      _drawLabel(
        canvas,
        outer.center,
        room.name,
        scheme.onSurface,
        14,
        TextAlign.center,
      );
    } else {
      _drawDivisions(canvas, outer, divisions, false, 0);
    }

    _dimension(
      canvas,
      Offset(outer.left, outer.bottom + 20),
      Offset(outer.right, outer.bottom + 20),
      feet(room.widthFeet),
    );
    _dimension(
      canvas,
      Offset(outer.left - 20, outer.bottom),
      Offset(outer.left - 20, outer.top),
      feet(room.heightFeet),
      vertical: true,
    );
  }

  void _drawDivisions(
    Canvas canvas,
    Rect rect,
    List<CubiDivision> divisions,
    bool horizontal,
    int depth,
  ) {
    final total = divisions.fold(0.0, (sum, item) {
      return sum + math.max(horizontal ? item.heightFeet : item.widthFeet, .1);
    });
    var cursor = horizontal ? rect.top : rect.left;
    for (final division in divisions) {
      final ratio =
          math.max(horizontal ? division.heightFeet : division.widthFeet, .1) /
          total;
      final childRect = horizontal
          ? Rect.fromLTWH(rect.left, cursor, rect.width, rect.height * ratio)
          : Rect.fromLTWH(cursor, rect.top, rect.width * ratio, rect.height);
      cursor += horizontal ? childRect.height : childRect.width;

      final fill = Paint()
        ..color = Color.alphaBlend(
          scheme.primary.withValues(alpha: .04 + depth * .03),
          scheme.surface,
        );
      final stroke = Paint()
        ..color = scheme.outline
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      canvas.drawRect(childRect, fill);
      canvas.drawRect(childRect, stroke);

      final label =
          '${division.label.isEmpty ? division.kind : division.label}\n'
          '${feet(division.widthFeet)} x ${feet(division.heightFeet)}';
      _drawLabel(
        canvas,
        childRect.center,
        label,
        scheme.onSurface,
        11,
        TextAlign.center,
      );

      if (division.children.isNotEmpty) {
        _drawDivisions(
          canvas,
          childRect.deflate(10),
          division.children,
          division.horizontalSplit,
          depth + 1,
        );
      }
    }
  }

  void _dimension(
    Canvas canvas,
    Offset start,
    Offset end,
    String label, {
    bool vertical = false,
  }) {
    final paint = Paint()
      ..color = scheme.secondary
      ..strokeWidth = 1.4;
    canvas.drawLine(start, end, paint);
    canvas.drawCircle(start, 3, paint);
    canvas.drawCircle(end, 3, paint);
    _drawLabel(
      canvas,
      Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2),
      label,
      scheme.secondary,
      11,
      TextAlign.center,
      vertical: vertical,
    );
  }

  void _drawLabel(
    Canvas canvas,
    Offset center,
    String text,
    Color color,
    double size,
    TextAlign align, {
    bool vertical = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w700,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '...',
    )..layout(maxWidth: vertical ? 80 : 130);
    canvas.save();
    if (vertical) {
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-math.pi / 2);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    } else {
      painter.paint(
        canvas,
        Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CubiLayoutPainter oldDelegate) {
    return oldDelegate.room != room || oldDelegate.scheme != scheme;
  }
}

class LayoutPreview extends StatelessWidget {
  const LayoutPreview({super.key, required this.room});

  final CubiRoom room;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: CubiLayoutPainter(
        room: room,
        scheme: Theme.of(context).colorScheme,
      ),
      child: const SizedBox.expand(),
    );
  }
}
