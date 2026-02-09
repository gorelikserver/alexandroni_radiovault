import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/user_role.dart';
import '../../../domain/entities/app_user.dart';
import '../../../domain/entities/department.dart';
import '../../providers/department_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/hebrew_text_field.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  final AppUser? user; // null for new user, non-null for edit

  const UserFormScreen({
    super.key,
    this.user,
  });

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.user;
  String? _selectedDepartmentId;
  bool _isActive = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.user != null) {
      _populateFormWithUser(widget.user!);
    }
  }

  void _populateFormWithUser(AppUser user) {
    _emailController.text = user.email;
    _fullNameController.text = user.fullName;
    _phoneController.text = user.phone ?? '';
    _selectedDepartmentId = user.departmentId;
    _selectedRole = user.role;
    _isActive = user.isActive;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.user != null;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  AppTheme.primaryColor.withOpacity(0.1),
                  AppTheme.accentColor.withOpacity(0.05),
                ],
              ),
            ),
          ),
          // Content
          CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                pinned: true,
                expandedHeight: 120,
                backgroundColor: AppTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    isEditMode ? AppStrings.editUser : AppStrings.addUser,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  centerTitle: true,
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppTheme.primaryColor,
                          AppTheme.accentColor,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Form
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Avatar Section
                        Center(
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor:
                                _selectedRole.color.withOpacity(0.2),
                            child: Text(
                              _fullNameController.text.isNotEmpty
                                  ? _fullNameController.text[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: _selectedRole.color,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Basic Information Card
                        _buildCard(
                          title: 'פרטים אישיים',
                          icon: Icons.person_outline,
                          children: [
                            HebrewTextField(
                              controller: _fullNameController,
                              label: AppStrings.fullName,
                              hint: 'לדוגמה: יוסי כהן',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.fieldRequired;
                                }
                                return null;
                              },
                              onChanged: (value) {
                                setState(() {}); // Rebuild to update avatar
                              },
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _emailController,
                              label: AppStrings.email,
                              hint: 'example@example.com',
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.fieldRequired;
                                }
                                final emailRegex =
                                    RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                                if (!emailRegex.hasMatch(value)) {
                                  return AppStrings.invalidEmail;
                                }
                                return null;
                              },
                              enabled:
                                  !isEditMode, // Can't change email in edit mode
                            ),
                            if (!isEditMode) ...[
                              const SizedBox(height: 16),
                              HebrewTextField(
                                controller: _passwordController,
                                label: AppStrings.password,
                                hint: 'מינימום 6 תווים',
                                obscureText: _obscurePassword,
                                validator: (value) {
                                  if (!isEditMode) {
                                    if (value == null || value.isEmpty) {
                                      return AppStrings.fieldRequired;
                                    }
                                    if (value.length < 6) {
                                      return AppStrings.passwordTooShort;
                                    }
                                  }
                                  return null;
                                },
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _phoneController,
                              label: AppStrings.phone,
                              hint: '050-1234567',
                              keyboardType: TextInputType.phone,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Work Information Card
                        _buildCard(
                          title: 'פרטי עבודה',
                          icon: Icons.work_outline,
                          children: [
                            _buildDepartmentSelector(),
                            const SizedBox(height: 16),
                            // Role Selector
                            Text(
                              AppStrings.role,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[700],
                              ),
                              textAlign: TextAlign.right,
                            ),
                            const SizedBox(height: 8),
                            _buildRoleSelector(),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Status Card
                        _buildCard(
                          title: AppStrings.status,
                          icon: Icons.toggle_on_outlined,
                          children: [
                            SwitchListTile(
                              value: _isActive,
                              onChanged: (value) {
                                setState(() {
                                  _isActive = value;
                                });
                              },
                              title: Text(
                                _isActive
                                    ? AppStrings.active
                                    : AppStrings.inactive,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: _isActive
                                      ? AppTheme.successColor
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              activeThumbColor: AppTheme.successColor,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Submit Button
                        ElevatedButton(
                          onPressed: _isLoading ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(isEditMode ? Icons.save : Icons.add),
                                    const SizedBox(width: 8),
                                    Text(
                                      isEditMode
                                          ? AppStrings.save
                                          : AppStrings.add,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Loading Overlay
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: UserRole.values.map((role) {
        final isSelected = _selectedRole == role;
        return ChoiceChip(
          label: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                role.icon,
                size: 20,
                color: isSelected ? Colors.white : role.color,
              ),
              const SizedBox(height: 4),
              Text(role.hebrewName),
            ],
          ),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _selectedRole = role;
              });
            }
          },
          selectedColor: role.color,
          backgroundColor: role.color.withOpacity(0.1),
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        );
      }).toList(),
    );
  }

  Widget _buildDepartmentSelector() {
    final departmentsAsync = ref.watch(departmentsProvider);

    return departmentsAsync.when(
      data: (departments) {
        final activeDepartments =
            departments.where((d) => d.isActive).toList();

        final validDepartmentId = _selectedDepartmentId != null &&
                activeDepartments
                    .any((d) => d.id == _selectedDepartmentId)
            ? _selectedDepartmentId
            : null;

        return DropdownButtonFormField<String>(
          initialValue: validDepartmentId,
          decoration: InputDecoration(
            labelText: AppStrings.department,
            hintText: AppStrings.department,
            hintTextDirection: TextDirection.rtl,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            prefixIcon: const Icon(Icons.business),
          ),
          items: activeDepartments.map((Department department) {
            return DropdownMenuItem<String>(
              value: department.id,
              child: Text(
                department.name,
                textDirection: TextDirection.rtl,
              ),
            );
          }).toList(),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return AppStrings.fieldRequired;
            }
            return null;
          },
          onChanged: (value) {
            setState(() => _selectedDepartmentId = value);
          },
        );
      },
      loading: () => const LinearProgressIndicator(),
      error: (error, stack) => Text(
        'שגיאה בטעינת מחלקות: $error',
        style: const TextStyle(color: Colors.red),
        textDirection: TextDirection.rtl,
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = AppUser(
        id: widget.user?.id ?? '',
        email: _emailController.text.trim(),
        fullName: _fullNameController.text.trim(),
        role: _selectedRole,
        departmentId: _selectedDepartmentId,
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        isActive: _isActive,
        createdAt: widget.user?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (widget.user != null) {
        // Update existing user
        await ref.read(userRepositoryProvider).updateUser(user);
      } else {
        // Create new user
        await ref.read(userRepositoryProvider).createUser(
              user,
              _passwordController.text,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.user != null
                  ? AppStrings.updatedSuccessfully
                  : AppStrings.savedSuccessfully,
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.of(context).pop(true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppStrings.errorOccurred}: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
