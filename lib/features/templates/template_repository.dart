import 'package:isar/isar.dart';

import '../../shared/models/cubiplan_models.dart';

class TemplateRepository {
  TemplateRepository(this._isar);

  final Isar _isar;

  Stream<List<QuotationTemplate>> watchTemplates() {
    return _isar.quotationTemplates.where().sortByUpdatedAtDesc().watch(
      fireImmediately: true,
    );
  }

  Future<void> seedIfEmpty() async {
    final count = await _isar.quotationTemplates.count();
    if (count > 0) return;
    final template = QuotationTemplate()
      ..name = 'Standard Quotation'
      ..updatedAt = DateTime.now()
      ..body = '''
Project: {project_name}
Customer: {customer_name}

{room_name}:
{room_area} x rate = {grand_total}

Total: {grand_total}
''';
    await save(template);
  }

  Future<int> save(QuotationTemplate template) {
    template.updatedAt = DateTime.now();
    return _isar.writeTxn(() => _isar.quotationTemplates.put(template));
  }

  Future<void> delete(int id) {
    return _isar.writeTxn(() => _isar.quotationTemplates.delete(id));
  }
}
