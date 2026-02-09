import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/enums/device_status.dart';
import '../../../core/localization/app_strings.dart';
import '../../../domain/entities/device.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/supabase_service.dart';
import '../../providers/device_provider.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../widgets/hebrew_text_field.dart';

/// Screen for updating device status (broken, maintenance, returned to warehouse)
class DeviceStatusUpdateScreen extends ConsumerStatefulWidget {
  final Device device;

  const DeviceStatusUpdateScreen({
    super.key,
    required this.device,
  });

  @override
  ConsumerState<DeviceStatusUpdateScreen> createState() =>
      _DeviceStatusUpdateScreenState();
}

class _DeviceStatusUpdateScreenState
    extends ConsumerState<DeviceStatusUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  DeviceStatus? _selectedStatus;
  XFile? _selectedImage;
  bool _isLoading = false;

  // Status options for updating (exclude available, checkedOut, inTransit)
  final List<DeviceStatus> _statusOptions = [
    DeviceStatus.maintenance,
    DeviceStatus.broken,
    DeviceStatus.returnedToWarehouse,
    DeviceStatus.retired,
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('שגיאה בצילום תמונה: $e')),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('שגיאה בבחירת תמונה: $e')),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('בחר מקור תמונה'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('צלם תמונה חדשה'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('בחר מהגלריה'),
                onTap: () {
                  Navigator.pop(context);
                  _pickFromGallery();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitStatusUpdate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedStatus == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('יש לבחור סטטוס')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String? photoUrl;

      // Upload photo if selected
      if (_selectedImage != null) {
        final storageService = StorageService(SupabaseService.client);
        final photoBytes = await _selectedImage!.readAsBytes();

        photoUrl = await storageService.uploadDevicePhoto(
          photoBytes: photoBytes,
          deviceId: widget.device.id,
          transactionId: 'status_update',
        );
      }

      // Update device status through provider
      final success =
          await ref.read(devicesProvider.notifier).updateDeviceStatus(
                deviceId: widget.device.id,
                newStatus: _selectedStatus!.name,
                notes: _notesController.text.trim(),
                photoUrl: photoUrl,
              );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('הסטטוס עודכן בהצלחה ל-${_selectedStatus!.hebrewName}'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate success
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('שגיאה בעדכון הסטטוס'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('שגיאה בעדכון הסטטוס: $e'),
            backgroundColor: Colors.red,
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

  @override
  Widget build(BuildContext context) {
    return HebrewScaffold(
      title: 'עדכון סטטוס מכשיר',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Device info card
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.device.modelType,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'מזהה: ${widget.device.deviceId}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            'סטטוס נוכחי: ',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  widget.device.status.color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: widget.device.status.color,
                              ),
                            ),
                            child: Text(
                              widget.device.status.hebrewName,
                              style: TextStyle(
                                color: widget.device.status.color,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Status selector
              const Text(
                'סטטוס חדש',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<DeviceStatus>(
                initialValue: _selectedStatus,
                decoration: InputDecoration(
                  hintText: 'בחר סטטוס',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                items: _statusOptions.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Row(
                      children: [
                        Icon(
                          _getStatusIcon(status),
                          color: status.color,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(status.hebrewName),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'יש לבחור סטטוס';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Notes field (required)
              const Text(
                'הערות וסיבה לשינוי',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              HebrewTextField(
                controller: _notesController,
                label: 'פרט את הסיבה לשינוי הסטטוס',
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'יש למלא הערות';
                  }
                  if (value.trim().length < 10) {
                    return 'יש לכתוב לפחות 10 תווים';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Photo attachment
              const Text(
                'תמונה (אופציונלי)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (_selectedImage != null)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_selectedImage!.path),
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            _selectedImage = null;
                          });
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                )
              else
                OutlinedButton.icon(
                  onPressed: _showImageSourceDialog,
                  icon: const Icon(Icons.add_a_photo),
                  label: const Text('הוסף תמונה'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              const SizedBox(height: 32),

              // Info card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'עדכון הסטטוס יתועד ביומן המערכת ויישלח לכל המשתמשים הרלוונטיים',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Submit button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitStatusUpdate,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'עדכן סטטוס',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getStatusIcon(DeviceStatus status) {
    switch (status) {
      case DeviceStatus.maintenance:
        return Icons.build_circle;
      case DeviceStatus.broken:
        return Icons.warning;
      case DeviceStatus.returnedToWarehouse:
        return Icons.warehouse;
      case DeviceStatus.retired:
        return Icons.delete_forever;
      default:
        return Icons.radio;
    }
  }
}
