import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import 'core/database/providers.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/formatters.dart';
import 'features/auth/auth_controller.dart';
import 'features/estimation/estimation_service.dart';
import 'features/export/pdf_export_service.dart';
import 'shared/models/cubiplan_models.dart';
import 'shared/widgets/responsive_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: CubiPlanApp()));
}

class CubiPlanApp extends ConsumerWidget {
  const CubiPlanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final router = GoRouter(
      initialLocation: auth.isLoggedIn ? '/' : '/login',
      redirect: (context, state) {
        final loggingIn = state.matchedLocation == '/login';
        if (!auth.isLoggedIn && !loggingIn) return '/login';
        if (auth.isLoggedIn && loggingIn) return '/';
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const AuthScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/project/:id',
          builder: (_, state) => ProjectDetailScreen(
            projectId: int.parse(state.pathParameters['id']!),
          ),
        ),
      ],
    );

    return MaterialApp.router(
      title: 'CubiPlan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: router,
    );
  }
}

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final email = TextEditingController(text: 'designer@cubiplan.local');
  final password = TextEditingController(text: 'cubiplan');
  var remember = true;
  var register = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.foundation, size: 52, color: scheme.primary),
                  const SizedBox(height: 18),
                  Text(
                    'CubiPlan',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Offline interiors, layouts, estimates, and quotations.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 28),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Login'),
                        icon: Icon(Icons.login),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Register'),
                        icon: Icon(Icons.person_add_alt),
                      ),
                    ],
                    selected: {register},
                    onSelectionChanged: (value) =>
                        setState(() => register = value.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Checkbox(
                        value: remember,
                        onChanged: (value) =>
                            setState(() => remember = value ?? true),
                      ),
                      const Text('Remember login'),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _message(
                          context,
                          'Password reset is ready for local accounts in Phase 1.',
                        ),
                        child: const Text('Forgot password'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () {
                      final controller = ref.read(
                        authControllerProvider.notifier,
                      );
                      register
                          ? controller.register(email.text, remember)
                          : controller.login(email.text, remember);
                    },
                    icon: Icon(register ? Icons.person_add_alt : Icons.login),
                    label: Text(register ? 'Create Account' : 'Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    return ResponsiveScaffold(
      title: 'CubiPlan',
      actions: [
        IconButton(
          tooltip: 'Logout',
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          icon: const Icon(Icons.logout),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showProjectDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
      ),
      body: projects.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Database error: $error')),
        data: (items) {
          final totalArea = items.fold(
            0.0,
            (sum, item) => sum + item.totalArea,
          );
          final grandTotal = items.fold(
            0.0,
            (sum, item) => sum + item.finalAmount,
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 760;
                  return GridView.count(
                    crossAxisCount: wide ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: wide ? 2.25 : 1.55,
                    children: [
                      MetricCard(
                        icon: Icons.business_center,
                        label: 'Projects',
                        value: '${items.length}',
                      ),
                      MetricCard(
                        icon: Icons.square_foot,
                        label: 'Total Area',
                        value: sqft(totalArea),
                      ),
                      MetricCard(
                        icon: Icons.receipt_long,
                        label: 'Pipeline',
                        value: money(grandTotal),
                      ),
                      MetricCard(
                        icon: Icons.description,
                        label: 'Templates',
                        value: 'Reusable',
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                'Recent projects',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              for (final project in items) ProjectCard(project: project),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('Create your first interior project to begin.'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ProjectCard extends ConsumerWidget {
  const ProjectCard({super.key, required this.project});

  final CubiProject project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.go('/project/${project.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                child: Text(project.projectName.characters.first.toUpperCase()),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.projectName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${project.isDraft ? 'Draft • ' : ''}${project.customerName.isEmpty ? 'No customer' : project.customerName} • ${project.rooms.length} spaces',
                    ),
                  ],
                ),
              ),
              Text(
                '${sqft(project.totalArea)}\n${money(project.finalAmount)}',
                textAlign: TextAlign.end,
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  final repo = ref.read(projectRepositoryProvider);
                  if (value == 'edit') {
                    showProjectDialog(context, ref, project: project);
                  }
                  if (value == 'duplicate') {
                    await repo.duplicateProject(project);
                  }
                  if (value == 'delete') await repo.deleteProject(project.id);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    return projects.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) => Scaffold(body: Center(child: Text('$error'))),
      data: (items) {
        final project = items.where((item) => item.id == projectId).firstOrNull;
        if (project == null) {
          return const Scaffold(body: Center(child: Text('Project not found')));
        }
        return ResponsiveScaffold(
          title: project.projectName,
          actions: [
            IconButton(
              tooltip: 'Copy estimate',
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: buildEstimateText(project)),
                );
                if (context.mounted) _message(context, 'Estimate copied.');
              },
              icon: const Icon(Icons.copy_all),
            ),
            IconButton(
              tooltip: 'Share text',
              onPressed: () => SharePlus.instance.share(
                ShareParams(text: buildEstimateText(project)),
              ),
              icon: const Icon(Icons.ios_share),
            ),
            IconButton(
              tooltip: 'Share PDF',
              onPressed: () => PdfExportService.shareQuotation(project),
              icon: const Icon(Icons.picture_as_pdf),
            ),
          ],
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showRoomDialog(context, ref, project),
            icon: const Icon(Icons.add_home_work),
            label: const Text('Add Space'),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 900;
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: ProjectWorkspace(project: project),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: EstimationPanel(project: project),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        SizedBox(
                          height: 560,
                          child: ProjectWorkspace(project: project),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 620,
                          child: EstimationPanel(project: project),
                        ),
                      ],
                    );
            },
          ),
        );
      },
    );
  }
}

class ProjectWorkspace extends ConsumerWidget {
  const ProjectWorkspace({super.key, required this.project});

  final CubiProject project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Estimation Workspace',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                icon: Icons.square_foot,
                label: 'Project Area',
                value: sqft(project.totalArea),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                icon: Icons.currency_rupee,
                label: 'Final Amount',
                value: money(project.finalAmount),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < project.rooms.length; i++)
          RoomTile(project: project, room: project.rooms[i], index: i),
        if (project.rooms.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('Add a space to start item-wise area calculation.'),
              ),
            ),
          ),
      ],
    );
  }
}

class RoomTile extends ConsumerWidget {
  const RoomTile({
    super.key,
    required this.project,
    required this.room,
    required this.index,
  });

  final CubiProject project;
  final CubiRoom room;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.meeting_room),
        title: Text(
          room.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text('${room.divisions.length} items • ${sqft(room.area)}'),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            if (value == 'edit') {
              showRoomDialog(
                context,
                ref,
                project,
                room: room,
                roomIndex: index,
              );
            }
            if (value == 'delete') {
              final rooms = [...project.rooms]..removeAt(index);
              project.rooms = rooms;
              await ref.read(projectRepositoryProvider).saveProject(project);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Rename/Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
        children: [
          for (var i = 0; i < room.divisions.length; i++)
            ListTile(
              leading: const Icon(Icons.view_column),
              title: Text(room.divisions[i].kind),
              subtitle: Text(_itemSummary(room.divisions[i])),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'edit') {
                    showDivisionDialog(
                      context,
                      ref,
                      project,
                      index,
                      item: room.divisions[i],
                      itemIndex: i,
                    );
                  }
                  if (value == 'delete') {
                    final items = [
                      ...project.rooms[index].divisions.map(
                        (item) => item.copy(),
                      ),
                    ]..removeAt(i);
                    _replaceProjectRoom(
                      project,
                      index,
                      project.rooms[index].copy()..divisions = items,
                    );
                    await ref
                        .read(projectRepositoryProvider)
                        .saveProject(project);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${room.name} Total: ${sqft(room.area)}',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () =>
                    showDivisionDialog(context, ref, project, index),
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('Add item'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EstimationPanel extends ConsumerWidget {
  const EstimationPanel({super.key, required this.project});

  final CubiProject project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Pricing',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _MoneyField(
                  label: 'Rate per sq.ft',
                  value: project.pricePerSqft,
                  onChanged: (v) => _savePrice(ref, project..pricePerSqft = v),
                ),
                const Divider(height: 28),
                _totalRow('Total Area', sqft(project.totalArea)),
                _totalRow('Rate', money(project.pricePerSqft)),
                _totalRow(
                  'Final Amount',
                  '${cleanNumber(project.totalArea)} × ${cleanNumber(project.pricePerSqft)} = ${money(project.finalAmount)}',
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Space-wise totals',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        for (final room in project.rooms)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(room.name),
            subtitle: Text(sqft(room.area)),
            trailing: Text(money(room.area * project.pricePerSqft)),
          ),
        const SizedBox(height: 16),
        Text(
          'Copy Preview',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              buildEstimateText(project),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                height: 1.35,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _savePrice(WidgetRef ref, CubiProject project) {
    return ref.read(projectRepositoryProvider).saveProject(project);
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyField extends StatefulWidget {
  const _MoneyField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  State<_MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<_MoneyField> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.value.toStringAsFixed(0));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (value) => widget.onChanged(double.tryParse(value) ?? 0),
        onTapOutside: (_) =>
            widget.onChanged(double.tryParse(controller.text) ?? 0),
      ),
    );
  }
}

Future<void> showProjectDialog(
  BuildContext context,
  WidgetRef ref, {
  CubiProject? project,
}) async {
  final name = TextEditingController(text: project?.projectName ?? '');
  final customer = TextEditingController(text: project?.customerName ?? '');
  final phone = TextEditingController(text: project?.phoneNumber ?? '');
  final address = TextEditingController(text: project?.siteAddress ?? '');
  final location = TextEditingController(text: project?.locationUrl ?? '');
  final notes = TextEditingController(text: project?.notes ?? '');

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(project == null ? 'Create Project' : 'Edit Project'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Project name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: customer,
                  decoration: const InputDecoration(
                    labelText: 'Customer name (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phone,
                  decoration: const InputDecoration(
                    labelText: 'Customer number (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: address,
                  decoration: const InputDecoration(labelText: 'Site address'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(
                    labelText: 'Location URL (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: Navigator.of(context).pop,
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () async {
              await _saveProjectFromDialog(
                context,
                ref,
                project,
                name,
                customer,
                phone,
                address,
                location,
                notes,
                isDraft: true,
              );
            },
            child: const Text('Save Draft'),
          ),
          FilledButton(
            onPressed: () => _saveProjectFromDialog(
              context,
              ref,
              project,
              name,
              customer,
              phone,
              address,
              location,
              notes,
              isDraft: false,
            ),
            child: const Text('Create Project'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _saveProjectFromDialog(
  BuildContext context,
  WidgetRef ref,
  CubiProject? project,
  TextEditingController name,
  TextEditingController customer,
  TextEditingController phone,
  TextEditingController address,
  TextEditingController location,
  TextEditingController notes, {
  required bool isDraft,
}) async {
  final now = DateTime.now();
  final target = project ?? CubiProject()
    ..createdAt = now
    ..date = now;
  target
    ..projectName = name.text.trim().isEmpty
        ? 'Untitled Project'
        : name.text.trim()
    ..customerName = customer.text.trim()
    ..phoneNumber = phone.text.trim()
    ..siteAddress = address.text.trim()
    ..locationUrl = location.text.trim()
    ..projectType = 'Interior Estimation'
    ..notes = notes.text.trim()
    ..isDraft = isDraft
    ..updatedAt = now;
  final id = await ref.read(projectRepositoryProvider).saveProject(target);
  if (context.mounted) {
    Navigator.pop(context);
    context.go('/project/$id');
  }
}

Future<void> showRoomDialog(
  BuildContext context,
  WidgetRef ref,
  CubiProject project, {
  CubiRoom? room,
  int? roomIndex,
}) async {
  final notes = TextEditingController(text: room?.notes ?? '');
  var type = spaceTypes.contains(room?.roomType)
      ? room!.roomType
      : spaceTypes.first;

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(room == null ? 'Add Space' : 'Edit Space'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: type,
                items: [
                  for (final item in spaceTypes)
                    DropdownMenuItem(value: item, child: Text(item)),
                ],
                onChanged: (value) => setState(() => type = value ?? type),
                decoration: const InputDecoration(labelText: 'Space'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notes,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: Navigator.of(context).pop,
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final target = room ?? CubiRoom();
              target
                ..name = type
                ..roomType = type
                ..notes = notes.text.trim();
              if (roomIndex == null) {
                project.rooms = [...project.rooms, target];
              } else {
                final rooms = [...project.rooms];
                rooms[roomIndex] = target;
                project.rooms = rooms;
              }
              await ref.read(projectRepositoryProvider).saveProject(project);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showDivisionDialog(
  BuildContext context,
  WidgetRef ref,
  CubiProject project,
  int roomIndex, {
  CubiDivision? item,
  int? itemIndex,
}) async {
  final width = TextEditingController(text: (item?.widthFeet ?? 5).toString());
  final height = TextEditingController(
    text: (item?.heightFeet ?? 7.5).toString(),
  );
  final quantity = TextEditingController(
    text: (item?.quantity ?? 1).toString(),
  );
  final plateWidth = TextEditingController(
    text: (item?.plateWidthFeet ?? 0).toString(),
  );
  final plateHeight = TextEditingController(
    text: (item?.plateHeightFeet ?? 0).toString(),
  );
  final plateQuantity = TextEditingController(
    text: (item?.plateQuantity ?? 0).toString(),
  );
  final notes = TextEditingController(text: item?.notes ?? '');
  var kind = item?.kind ?? itemTypes.first;
  var hasInnerPlates = item?.hasInnerPlates ?? false;

  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(item == null ? 'Add Item' : 'Edit Item'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  items: [
                    for (final item in itemTypes)
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: (value) => setState(() => kind = value ?? kind),
                  decoration: const InputDecoration(labelText: 'Item type'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: width,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Width ft',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: height,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Height ft',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Qty'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: hasInnerPlates,
                  onChanged: (value) => setState(() => hasInnerPlates = value),
                  title: const Text('Add cupboard inner plates'),
                  subtitle: const Text('Adds plate area to this item total'),
                ),
                if (hasInnerPlates) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: plateWidth,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Plate width ft',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: plateHeight,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Plate height ft',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: plateQuantity,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Plates',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: Navigator.of(context).pop,
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final target = item ?? CubiDivision();
              target
                ..label = kind
                ..kind = kind
                ..widthFeet = double.tryParse(width.text) ?? 0
                ..heightFeet = double.tryParse(height.text) ?? 0
                ..quantity = double.tryParse(quantity.text) ?? 1
                ..hasInnerPlates = hasInnerPlates
                ..plateWidthFeet = hasInnerPlates
                    ? double.tryParse(plateWidth.text) ?? 0
                    : 0
                ..plateHeightFeet = hasInnerPlates
                    ? double.tryParse(plateHeight.text) ?? 0
                    : 0
                ..plateQuantity = hasInnerPlates
                    ? double.tryParse(plateQuantity.text) ?? 0
                    : 0
                ..notes = notes.text.trim();
              if (itemIndex == null) {
                _replaceProjectRoom(
                  project,
                  roomIndex,
                  project.rooms[roomIndex].copy()
                    ..divisions = [
                      ...project.rooms[roomIndex].divisions.map(
                        (item) => item.copy(),
                      ),
                      target,
                    ],
                );
              } else {
                final items = [
                  ...project.rooms[roomIndex].divisions.map(
                    (item) => item.copy(),
                  ),
                ];
                items[itemIndex] = target;
                _replaceProjectRoom(
                  project,
                  roomIndex,
                  project.rooms[roomIndex].copy()..divisions = items,
                );
              }
              await ref.read(projectRepositoryProvider).saveProject(project);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

void _message(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

void _replaceProjectRoom(CubiProject project, int roomIndex, CubiRoom room) {
  final rooms = [...project.rooms.map((room) => room.copy())];
  rooms[roomIndex] = room;
  project.rooms = rooms;
}

String _itemSummary(CubiDivision item) {
  return itemEstimateLine(item).replaceFirst('${item.kind} – ', '');
}
