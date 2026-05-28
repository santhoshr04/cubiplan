import '../../core/utils/formatters.dart';
import '../../shared/models/cubiplan_models.dart';

String buildEstimateText(CubiProject project) {
  final buffer = StringBuffer()..writeln('Area Calculation Details');

  for (final room in project.rooms) {
    buffer
      ..writeln()
      ..writeln(room.name);
    for (final item in room.divisions) {
      buffer.writeln(itemEstimateLine(item));
    }
    buffer
      ..writeln()
      ..writeln('${room.name} Total: ${sqft(room.area)}')
      ..writeln();
  }

  buffer
    ..writeln('Total Area:')
    ..writeln(sqft(project.totalArea))
    ..writeln()
    ..writeln('Rate per sq.ft:')
    ..writeln(money(project.pricePerSqft))
    ..writeln()
    ..writeln('Final Amount:')
    ..writeln(
      '${cleanNumber(project.totalArea)} × ${cleanNumber(project.pricePerSqft)} = ${money(project.finalAmount)}',
    );

  return buffer.toString();
}

String itemEstimateLine(CubiDivision item) {
  final quantity = item.quantity == 1 ? '' : ' (${cleanNumber(item.quantity)})';
  final base =
      '${item.kind} – ${cleanNumber(item.widthFeet)} × ${cleanNumber(item.heightFeet)}$quantity';
  if (!item.hasInnerPlates || item.innerPlateArea == 0) {
    return '$base = ${sqft(item.area)}';
  }
  return '$base + Plate – ${cleanNumber(item.plateWidthFeet)} × ${cleanNumber(item.plateHeightFeet)} (${cleanNumber(item.plateQuantity)}) = ${sqft(item.area)}';
}

String applyTemplate(QuotationTemplate template, CubiProject project) {
  final firstRoom = project.rooms.isEmpty ? null : project.rooms.first;
  return template.body
      .replaceAll('{project_name}', project.projectName)
      .replaceAll('{customer_name}', project.customerName)
      .replaceAll('{room_name}', firstRoom?.name ?? 'Room')
      .replaceAll('{room_area}', sqft(firstRoom?.area ?? project.totalArea))
      .replaceAll('{grand_total}', money(project.finalAmount));
}
