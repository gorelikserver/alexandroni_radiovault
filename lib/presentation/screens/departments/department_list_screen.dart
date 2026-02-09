import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/department.dart';
import '../../../presentation/providers/department_provider.dart';
import '../../../presentation/widgets/hebrew_scaffold.dart';

class DepartmentListScreen extends ConsumerWidget {
  const DepartmentListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departmentsAsync = ref.watch(departmentsProvider);

    return HebrewScaffold(
      title: 'Departments',
      body: departmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(child: Text('Error: $error')),
        data: (departments) {
          if (departments.isEmpty) {
            return const Center(child: Text('No departments found'));
          }

          return ListView.builder(
            itemCount: departments.length,
            itemBuilder: (context, index) {
              final dept = departments[index];
              return DepartmentCard(
                department: dept,
                onEdit: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DepartmentFormScreen(department: dept),
                    ),
                  );
                  if (result == true) {
                    ref.invalidate(departmentsProvider);
                  }
                },
                onDelete: () => _confirmDelete(context, ref, dept),
                onToggleStatus: () => _toggleStatus(context, ref, dept),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const DepartmentFormScreen(),
            ),
          );
          if (result == true) {
            ref.invalidate(departmentsProvider);
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  static Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Department dept) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text('Are you sure you want to delete ${dept.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final result = await ref
          .read(departmentRepositoryProvider)
          .deleteDepartment(dept.id);
      result.fold(
        (failure) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: ${failure.message}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Department deleted successfully'),
                backgroundColor: Colors.green,
              ),
            );
            ref.invalidate(departmentsProvider);
          }
        },
      );
    }
  }

  static Future<void> _toggleStatus(
      BuildContext context, WidgetRef ref, Department dept) async {
    final updatedDept = dept.copyWith(isActive: !dept.isActive);
    final result = await ref
        .read(departmentRepositoryProvider)
        .updateDepartment(updatedDept);
    result.fold(
      (failure) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${failure.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                dept.isActive
                    ? 'Department deactivated'
                    : 'Department activated',
              ),
              backgroundColor: Colors.green,
            ),
          );
          ref.invalidate(departmentsProvider);
        }
      },
    );
  }
}

class DepartmentCard extends ConsumerWidget {
  final Department department;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;

  const DepartmentCard({
    Key? key,
    required this.department,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        title: Text(department.name),
        subtitle: department.description != null
            ? Text(department.description!)
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(
              label: Text(department.isActive ? 'Active' : 'Inactive'),
              backgroundColor: department.isActive ? Colors.green : Colors.grey,
              labelStyle: const TextStyle(color: Colors.white),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  onDelete();
                } else if (value == 'toggle_status') {
                  onToggleStatus();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'toggle_status',
                  child: Row(
                    children: [
                      Icon(department.isActive
                          ? Icons.block
                          : Icons.check_circle),
                      const SizedBox(width: 8),
                      Text(department.isActive ? 'Deactivate' : 'Activate'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: onEdit,
      ),
    );
  }
}

class DepartmentFormScreen extends ConsumerStatefulWidget {
  final Department? department;

  const DepartmentFormScreen({Key? key, this.department}) : super(key: key);

  @override
  ConsumerState<DepartmentFormScreen> createState() =>
      _DepartmentFormScreenState();
}

class _DepartmentFormScreenState extends ConsumerState<DepartmentFormScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.department?.name ?? '');
    _descriptionController =
        TextEditingController(text: widget.department?.description ?? '');
    _isActive = widget.department?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Department name is required')),
      );
      return;
    }

    final controller = ref.read(departmentControllerProvider.notifier);

    final department = Department(
      id: widget.department?.id ?? '',
      name: _nameController.text,
      description: _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text,
      isActive: _isActive,
      createdAt: widget.department?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      if (widget.department == null) {
        await controller.createDepartment(department);
      } else {
        await controller.updateDepartment(department);
      }

      // Refresh the departments list
      ref.invalidate(departmentsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.department == null
              ? 'Department created successfully'
              : 'Department updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return HebrewScaffold(
      title:
          widget.department == null ? 'Create Department' : 'Edit Department',
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Department Name *',
                  hintText: 'e.g., IT, HR, Operations',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Optional description',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('Active'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value ?? true),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submit,
                child: Text(widget.department == null ? 'Create' : 'Update'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
