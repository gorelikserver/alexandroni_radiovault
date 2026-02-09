import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/enums/transaction_type.dart';
import '../../../core/enums/transaction_status.dart';
import '../../../domain/entities/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/device_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../widgets/hebrew_text_field.dart';
import '../../widgets/loading_indicator.dart';

/// Transaction Form Screen - Create new device transfer transactions
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key});

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedDeviceId;
  String? _selectedUserId;
  String? _selectedDepartment;
  final _quantityController = TextEditingController(text: '1');
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(devicesProvider);
    final usersAsync = ref.watch(usersProvider);
    final currentUser = ref.watch(currentUserProvider);

    return HebrewScaffold(
      title: 'תנועה חדשה',
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Instructions card
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'יצירת תנועת העברה',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                          textDirection: TextDirection.rtl,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'בחר מכשיר, משתמש ומחלקה ליצירת תנועת העברה. לאחר היצירה, המשתמש יצטרך לחתום ולצרף תמונה.',
                      style: TextStyle(fontSize: 14),
                      textDirection: TextDirection.rtl,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Device selector
            Text(
              'בחר מכשיר *',
              style: Theme.of(context).textTheme.titleMedium,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 8),
            devicesAsync.when(
              data: (devices) {
                final availableDevices =
                    devices.where((d) => d.isAvailableForAllocation).toList();

                // Only use selected device if it exists in the list, otherwise use null
                final validDeviceId = _selectedDeviceId != null &&
                        availableDevices.any((d) => d.id == _selectedDeviceId)
                    ? _selectedDeviceId
                    : null;

                return DropdownButtonFormField<String>(
                  initialValue: validDeviceId,
                  decoration: InputDecoration(
                    hintText: 'בחר מכשיר',
                    hintTextDirection: TextDirection.rtl,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.radio),
                  ),
                  items: availableDevices.map((device) {
                    return DropdownMenuItem(
                      value: device.id,
                      child: Text(
                        '${device.modelType} - ${device.deviceId} (זמין: ${device.availableQuantity})',
                        textDirection: TextDirection.rtl,
                      ),
                    );
                  }).toList(),
                  validator: (value) {
                    if (value == null) {
                      return AppStrings.fieldRequired;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() => _selectedDeviceId = value);
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (error, stack) => Text(
                'שגיאה בטעינת מכשירים: $error',
                style: const TextStyle(color: Colors.red),
                textDirection: TextDirection.rtl,
              ),
            ),
            const SizedBox(height: 20),

            // User selector
            Text(
              'בחר משתמש מקבל *',
              style: Theme.of(context).textTheme.titleMedium,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 8),
            usersAsync.when(
              data: (users) {
                // Filter users based on current user's role
                List<dynamic> filteredUsers;
                if (currentUser?.role.name == 'user') {
                  // Regular users can only create transactions to storekeeper/admin
                  filteredUsers = users
                      .where((u) =>
                          u.isActive &&
                          (u.role.name == 'storekeeper' ||
                              u.role.name == 'admin'))
                      .toList();
                } else {
                  // Admin/Storekeeper can create transactions to anyone
                  filteredUsers = users.where((u) => u.isActive).toList();
                }

                // Only use selected user if it exists in the filtered list
                final validUserId = _selectedUserId != null &&
                        filteredUsers.any((u) => u.id == _selectedUserId)
                    ? _selectedUserId
                    : null;

                return DropdownButtonFormField<String>(
                  initialValue: validUserId,
                  decoration: InputDecoration(
                    hintText: 'בחר משתמש',
                    hintTextDirection: TextDirection.rtl,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.person),
                  ),
                  items: filteredUsers.map((user) {
                    return DropdownMenuItem<String>(
                      value: user.id,
                      child: Text(
                        '${user.fullName} ${user.department != null ? "- ${user.department}" : ""}',
                        textDirection: TextDirection.rtl,
                      ),
                    );
                  }).toList(),
                  validator: (value) {
                    if (value == null) {
                      return AppStrings.fieldRequired;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() {
                      _selectedUserId = value;
                      // Auto-fill department from selected user
                      if (value != null) {
                        final selectedUser =
                            filteredUsers.firstWhere((u) => u.id == value);
                        if (selectedUser.department != null) {
                          _selectedDepartment = selectedUser.department;
                        }
                      }
                    });
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (error, stack) => Text(
                'שגיאה בטעינת משתמשים: $error',
                style: const TextStyle(color: Colors.red),
                textDirection: TextDirection.rtl,
              ),
            ),
            const SizedBox(height: 20),

            // Department selector
            Text(
              'בחר מחלקה *',
              style: Theme.of(context).textTheme.titleMedium,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 8),
            usersAsync.when(
              data: (users) {
                // Build list of unique departments from users plus standard options
                final departmentSet = <String>{
                  'IT',
                  'Security',
                  'Operations',
                  'Maintenance',
                };

                // Note: Department selection removed as we now use department_id FK
                // Users are assigned to departments via departmentId field

                final departments = departmentSet.toList()..sort();

                // Only use selected department if it exists in the list
                final validDepartment = _selectedDepartment != null &&
                        departments.contains(_selectedDepartment)
                    ? _selectedDepartment
                    : null;

                return DropdownButtonFormField<String>(
                  initialValue: validDepartment,
                  decoration: InputDecoration(
                    hintText: 'בחר מחלקה',
                    hintTextDirection: TextDirection.rtl,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.business),
                  ),
                  items: departments.map((dept) {
                    return DropdownMenuItem(
                      value: dept,
                      child: Text(dept, textDirection: TextDirection.rtl),
                    );
                  }).toList(),
                  validator: (value) {
                    if (value == null) {
                      return AppStrings.fieldRequired;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() => _selectedDepartment = value);
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (error, stack) => DropdownButtonFormField<String>(
                initialValue: null,
                decoration: InputDecoration(
                  hintText: 'בחר מחלקה',
                  hintTextDirection: TextDirection.rtl,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.business),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'IT',
                      child: Text('IT', textDirection: TextDirection.rtl)),
                  DropdownMenuItem(
                      value: 'Security',
                      child: Text('אבטחה', textDirection: TextDirection.rtl)),
                  DropdownMenuItem(
                      value: 'Operations',
                      child: Text('תפעול', textDirection: TextDirection.rtl)),
                  DropdownMenuItem(
                      value: 'Maintenance',
                      child: Text('תחזוקה', textDirection: TextDirection.rtl)),
                ],
                onChanged: (value) {
                  setState(() => _selectedDepartment = value);
                },
              ),
            ),
            const SizedBox(height: 20),

            // Quantity field
            HebrewTextField(
              label: AppStrings.quantity,
              controller: _quantityController,
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return AppStrings.fieldRequired;
                }
                final quantity = int.tryParse(value);
                if (quantity == null || quantity <= 0) {
                  return AppStrings.invalidNumber;
                }
                return null;
              },
            ),
            const SizedBox(height: 20),

            // Notes field (optional)
            HebrewTextField(
              label: 'הערות (אופציונלי)',
              controller: _notesController,
              maxLines: 3,
            ),
            const SizedBox(height: 32),

            // Submit button
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitTransaction,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const LoadingIndicator()
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        textDirection: TextDirection.rtl,
                        children: [
                          Icon(Icons.send),
                          SizedBox(width: 8),
                          Text(
                            'יצירת תנועה',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDeviceId == null ||
        _selectedUserId == null ||
        _selectedDepartment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            AppStrings.formIncomplete,
            textDirection: TextDirection.rtl,
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        throw Exception('משתמש לא מחובר');
      }

      final quantity = int.parse(_quantityController.text);

      // Generate transaction number (YYYYMM + random 5 digits)
      final now = DateTime.now();
      final yearMonth = '${now.year}${now.month.toString().padLeft(2, '0')}';
      final randomNum =
          (10000 + (DateTime.now().millisecondsSinceEpoch % 90000))
              .toString()
              .padLeft(5, '0');
      final transactionNumber = '$yearMonth$randomNum';

      // Create transaction entity
      final transaction = Transaction(
        id: const Uuid().v4(),
        transactionNumber: transactionNumber,
        transactionType: TransactionType.transfer,
        deviceId: _selectedDeviceId!,
        fromUserId: currentUser.id,
        toUserId: _selectedUserId!,
        quantity: quantity,
        departmentId:
            _selectedDepartment != null && _selectedDepartment!.isNotEmpty
                ? _selectedDepartment
                : null,
        status: TransactionStatus.draft,
        formData: {
          'notes': _notesController.text,
        },
        initiatedBy: currentUser.id,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Submit via provider
      final success = await ref
          .read(transactionControllerProvider.notifier)
          .createTransaction(
            transaction,
            currentUser.role,
            _selectedUserId!,
          );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              AppStrings.transactionCreated,
              textDirection: TextDirection.rtl,
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      } else {
        throw Exception('יצירת התנועה נכשלה');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'שגיאה: $e',
              textDirection: TextDirection.rtl,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
