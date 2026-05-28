import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../../shared/models/cubiplan_models.dart';

class CubiPlanDatabase {
  CubiPlanDatabase._();

  static Future<Isar> open() async {
    if (Isar.instanceNames.contains('cubiplan')) {
      return Isar.getInstance('cubiplan')!;
    }

    final directory = await getApplicationDocumentsDirectory();
    return Isar.open(
      [CubiProjectSchema, QuotationTemplateSchema, LocalUserSchema],
      directory: directory.path,
      name: 'cubiplan',
    );
  }
}
