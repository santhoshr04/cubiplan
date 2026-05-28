import 'package:isar/isar.dart';

import '../../shared/models/cubiplan_models.dart';

class ProjectRepository {
  ProjectRepository(this._isar);

  final Isar _isar;

  Stream<List<CubiProject>> watchProjects() {
    return _isar.cubiProjects.where().sortByUpdatedAtDesc().watch(
      fireImmediately: true,
    );
  }

  Future<List<CubiProject>> allProjects() {
    return _isar.cubiProjects.where().sortByUpdatedAtDesc().findAll();
  }

  Future<CubiProject?> getProject(int id) => _isar.cubiProjects.get(id);

  Future<int> saveProject(CubiProject project) {
    project.updatedAt = DateTime.now();
    return _isar.writeTxn(() => _isar.cubiProjects.put(project));
  }

  Future<void> deleteProject(int id) {
    return _isar.writeTxn(() => _isar.cubiProjects.delete(id));
  }

  Future<int> duplicateProject(CubiProject project) {
    return saveProject(project.duplicate());
  }

  Future<void> seedIfEmpty() async {
    final count = await _isar.cubiProjects.count();
    if (count > 0) return;

    final project = CubiProject()
      ..projectName = 'Prestige Villa'
      ..customerName = 'Demo Customer'
      ..phoneNumber = '9876543210'
      ..siteAddress = 'Indiranagar, Bengaluru'
      ..locationUrl = ''
      ..projectType = 'Interior Estimation'
      ..date = DateTime.now()
      ..notes = 'Sample carpenter-style area calculation.'
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now()
      ..pricePerSqft = 240
      ..rooms = [
        CubiRoom()
          ..name = 'Kitchen'
          ..roomType = 'Kitchen'
          ..divisions = [
            CubiDivision()
              ..label = 'Slab Kitchen Door'
              ..kind = 'Slab Kitchen Door'
              ..widthFeet = 12.5
              ..heightFeet = 3,
            CubiDivision()
              ..label = 'Cupboard'
              ..kind = 'Cupboard'
              ..widthFeet = 5
              ..heightFeet = 7.5,
            CubiDivision()
              ..label = 'Kitchen Plate Stand'
              ..kind = 'Kitchen Plate Stand'
              ..widthFeet = 2
              ..heightFeet = 2
              ..quantity = 3,
          ],
        CubiRoom()
          ..name = 'Bedroom 1'
          ..roomType = 'Bedroom 1'
          ..divisions = [
            CubiDivision()
              ..label = 'Cupboard'
              ..kind = 'Cupboard'
              ..widthFeet = 5
              ..heightFeet = 7.5,
            CubiDivision()
              ..label = 'Loft'
              ..kind = 'Loft'
              ..widthFeet = 9
              ..heightFeet = 3,
          ],
      ];

    await saveProject(project);
  }
}
