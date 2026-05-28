import 'package:flutter_test/flutter_test.dart';

import 'package:cubiplan/shared/models/cubiplan_models.dart';

void main() {
  test('project totals are calculated from estimation items', () {
    final project = CubiProject()
      ..projectName = 'Test'
      ..customerName = 'Customer'
      ..phoneNumber = ''
      ..siteAddress = ''
      ..projectType = 'Kitchen'
      ..date = DateTime(2026)
      ..notes = ''
      ..createdAt = DateTime(2026)
      ..updatedAt = DateTime(2026)
      ..pricePerSqft = 1800
      ..rooms = [
        CubiRoom()
          ..name = 'Kitchen'
          ..roomType = 'Kitchen'
          ..divisions = [
            CubiDivision()
              ..kind = 'Kitchen Plate Stand'
              ..widthFeet = 2
              ..heightFeet = 2
              ..quantity = 3,
            CubiDivision()
              ..kind = 'Cupboard'
              ..widthFeet = 5
              ..heightFeet = 7.5,
          ],
      ];

    expect(project.totalArea, 49.5);
    expect(project.finalAmount, 89100);
  });
}
