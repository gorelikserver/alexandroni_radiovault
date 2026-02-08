import 'dart:io';
import 'dart:typed_data' show Uint8List;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/device_status.dart';
import '../../../domain/entities/device.dart';
import '../../providers/device_provider.dart';
import '../../widgets/hebrew_text_field.dart';
import '../../widgets/loading_indicator.dart';

class DeviceFormScreen extends ConsumerStatefulWidget {
  final Device? device; // null for new device, non-null for edit

  const DeviceFormScreen({
    super.key,
    this.device,
  });

  @override
  ConsumerState<DeviceFormScreen> createState() => _DeviceFormScreenState();
}

class _DeviceFormScreenState extends ConsumerState<DeviceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _deviceIdController = TextEditingController();
  final _modelTypeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _totalQuantityController = TextEditingController();
  final _minStockLevelController = TextEditingController();
  final _purchasePriceController = TextEditingController();

  DateTime? _purchaseDate;
  DeviceStatus _selectedStatus = DeviceStatus.available;
  File? _devicePhoto;
  XFile? _pickedFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.device != null) {
      _populateFormWithDevice(widget.device!);
    }
  }

  void _populateFormWithDevice(Device device) {
    _deviceIdController.text = device.deviceId;
    _modelTypeController.text = device.modelType;
    _descriptionController.text = device.description ?? '';
    _manufacturerController.text = device.manufacturer ?? '';
    _serialNumberController.text = device.serialNumber ?? '';
    _totalQuantityController.text = device.totalQuantity.toString();
    _minStockLevelController.text = device.minStockLevel.toString();
    _purchasePriceController.text = device.purchasePrice?.toString() ?? '';
    _purchaseDate = device.purchaseDate;
    _selectedStatus = device.status;
  }

  @override
  void dispose() {
    _deviceIdController.dispose();
    _modelTypeController.dispose();
    _descriptionController.dispose();
    _manufacturerController.dispose();
    _serialNumberController.dispose();
    _totalQuantityController.dispose();
    _minStockLevelController.dispose();
    _purchasePriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.device != null;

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
                  Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  Theme.of(context).colorScheme.secondary.withOpacity(0.05),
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
                backgroundColor: Theme.of(context).colorScheme.primary,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    isEditMode ? AppStrings.editDevice : AppStrings.addDevice,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  centerTitle: true,
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.secondary,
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
                        // Device Photo Section
                        _buildPhotoSection(),
                        const SizedBox(height: 24),

                        // Basic Information Card
                        _buildCard(
                          title: 'פרטים בסיסיים',
                          icon: Icons.info_outline,
                          children: [
                            HebrewTextField(
                              controller: _deviceIdController,
                              label: AppStrings.deviceId,
                              hint: 'לדוגמה: RAD-001',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.fieldRequired;
                                }
                                return null;
                              },
                              enabled:
                                  !isEditMode, // Can't change ID in edit mode
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _modelTypeController,
                              label: AppStrings.modelType,
                              hint: 'לדוגמה: Motorola DP4400',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.fieldRequired;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _descriptionController,
                              label: AppStrings.description,
                              hint: 'תיאור קצר של המכשיר',
                              maxLines: 3,
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _manufacturerController,
                              label: AppStrings.manufacturer,
                              hint: 'לדוגמה: Motorola',
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _serialNumberController,
                              label: AppStrings.serialNumber,
                              hint: 'מספר סידורי',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Quantity Card
                        _buildCard(
                          title: 'כמויות',
                          icon: Icons.inventory_outlined,
                          children: [
                            HebrewTextField(
                              controller: _totalQuantityController,
                              label: AppStrings.totalQuantity,
                              hint: '0',
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.fieldRequired;
                                }
                                final num = int.tryParse(value);
                                if (num == null || num < 0) {
                                  return AppStrings.invalidNumber;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _minStockLevelController,
                              label: AppStrings.minStockLevel,
                              hint: '0',
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.fieldRequired;
                                }
                                final num = int.tryParse(value);
                                if (num == null || num < 0) {
                                  return AppStrings.invalidNumber;
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Purchase Information Card
                        _buildCard(
                          title: 'פרטי רכישה',
                          icon: Icons.shopping_cart_outlined,
                          children: [
                            // Purchase Date
                            InkWell(
                              onTap: _selectPurchaseDate,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: AppStrings.purchaseDate,
                                  border: OutlineInputBorder(),
                                  suffixIcon: Icon(Icons.calendar_today),
                                ),
                                child: Text(
                                  _purchaseDate != null
                                      ? '${_purchaseDate!.day}/${_purchaseDate!.month}/${_purchaseDate!.year}'
                                      : 'בחר תאריך',
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            HebrewTextField(
                              controller: _purchasePriceController,
                              label: AppStrings.purchasePrice,
                              hint: '0.00',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              prefixText: '₪ ',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Status Card
                        _buildCard(
                          title: AppStrings.status,
                          icon: Icons.check_circle_outline,
                          children: [
                            _buildStatusSelector(),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // QR Code Preview (for edit mode)
                        if (isEditMode) ...[
                          _buildCard(
                            title: 'קוד QR',
                            icon: Icons.qr_code,
                            children: [
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: QrImageView(
                                    data: widget.device!.deviceId,
                                    version: QrVersions.auto,
                                    size: 200.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Submit Button
                        ElevatedButton(
                          onPressed: _isLoading ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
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
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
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

  Widget _buildPhotoSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'תמונת המכשיר',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            if (_pickedFile != null)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: kIsWeb
                        ? FutureBuilder<List<int>>(
                            future: _pickedFile!.readAsBytes(),
                            builder: (context, snapshot) {
                              if (snapshot.hasData) {
                                return Image.memory(
                                  Uint8List.fromList(snapshot.data!),
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                );
                              }
                              return const SizedBox(
                                height: 200,
                                child:
                                    Center(child: CircularProgressIndicator()),
                              );
                            },
                          )
                        : Image.file(
                            _devicePhoto!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton(
                      onPressed: () {
                        setState(() {
                          _devicePhoto = null;
                          _pickedFile = null;
                        });
                      },
                      icon: const Icon(Icons.close),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            else
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey[400]!,
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'אין תמונה',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (!kIsWeb)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text(AppStrings.takePhoto),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                if (!kIsWeb) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text(AppStrings.chooseFromGallery),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: DeviceStatus.values.map((status) {
        final isSelected = _selectedStatus == status;
        return ChoiceChip(
          label: Text(status.hebrewName),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _selectedStatus = status;
              });
            }
          },
          selectedColor: status.color,
          backgroundColor: Colors.grey[200],
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        _pickedFile = pickedFile;
        if (!kIsWeb) {
          _devicePhoto = File(pickedFile.path);
        }
      });
    }
  }

  Future<void> _selectPurchaseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _purchaseDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      locale: const Locale('he', 'IL'),
    );

    if (date != null) {
      setState(() {
        _purchaseDate = date;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final device = Device(
        id: widget.device?.id ?? '',
        deviceId: _deviceIdController.text.trim(),
        modelType: _modelTypeController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        manufacturer: _manufacturerController.text.trim().isEmpty
            ? null
            : _manufacturerController.text.trim(),
        serialNumber: _serialNumberController.text.trim().isEmpty
            ? null
            : _serialNumberController.text.trim(),
        totalQuantity: int.parse(_totalQuantityController.text),
        availableQuantity: widget.device?.availableQuantity ??
            int.parse(_totalQuantityController.text),
        minStockLevel: int.parse(_minStockLevelController.text),
        status: _selectedStatus,
        purchaseDate: _purchaseDate,
        purchasePrice: _purchasePriceController.text.isEmpty
            ? null
            : double.tryParse(_purchasePriceController.text),
        qrCode: null,
        createdBy: widget.device?.createdBy,
        createdAt: widget.device?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (widget.device != null) {
        // Update existing device
        await ref.read(deviceRepositoryProvider).updateDevice(device);
      } else {
        // Create new device
        await ref.read(deviceRepositoryProvider).createDevice(device);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.device != null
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
