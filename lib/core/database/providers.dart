import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/projects/project_repository.dart';
import '../../features/templates/template_repository.dart';
import 'isar_database.dart';

final isarProvider = FutureProvider((ref) async {
  final isar = await CubiPlanDatabase.open();
  await ProjectRepository(isar).seedIfEmpty();
  await TemplateRepository(isar).seedIfEmpty();
  return isar;
});

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final isar = ref.watch(isarProvider).requireValue;
  return ProjectRepository(isar);
});

final templateRepositoryProvider = Provider<TemplateRepository>((ref) {
  final isar = ref.watch(isarProvider).requireValue;
  return TemplateRepository(isar);
});

final projectsProvider = StreamProvider((ref) {
  return ref.watch(projectRepositoryProvider).watchProjects();
});

final templatesProvider = StreamProvider((ref) {
  return ref.watch(templateRepositoryProvider).watchTemplates();
});
