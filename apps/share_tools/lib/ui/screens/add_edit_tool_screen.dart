import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_core/share_tools_core.dart';
import 'package:share_tools_ui/share_tools_ui.dart';

import '../../state/auth_controller.dart';
import '../../state/tools_controller.dart';

class AddEditToolScreen extends StatefulWidget {
  const AddEditToolScreen({super.key, this.existingTool});

  final ToolItem? existingTool;

  bool get isEditing => existingTool != null;

  @override
  State<AddEditToolScreen> createState() => _AddEditToolScreenState();
}

class _AddEditToolScreenState extends State<AddEditToolScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late String _category;
  late String _condition;
  late int _maxBorrowDays;

  XFile? _pickedFile;
  Uint8List? _pickedBytes;
  bool _removeExistingImage = false;

  @override
  void initState() {
    super.initState();
    final tool = widget.existingTool;
    _titleController = TextEditingController(text: tool?.title ?? '');
    _descriptionController =
        TextEditingController(text: tool?.description ?? '');
    _category = tool?.category ?? ToolConstants.categories.first;
    _condition = tool?.condition ?? 'Good';
    _maxBorrowDays = tool?.maxBorrowDays ?? 7;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedFile = file;
        _pickedBytes = bytes;
        _removeExistingImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not access image: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showImageSourcePicker() {
    final hasImage = _pickedBytes != null ||
        (!_removeExistingImage &&
            (widget.existingTool?.imageUrl?.isNotEmpty ?? false));

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (hasImage)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                  ),
                  title: const Text(
                    'Remove photo',
                    style: TextStyle(color: AppColors.danger),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    setState(() {
                      _pickedFile = null;
                      _pickedBytes = null;
                      _removeExistingImage = true;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthController>();
    final toolsCtrl = context.read<ToolsController>();
    final profile = auth.profile;
    if (profile == null) return;

    bool ok;
    if (widget.isEditing) {
      ok = await toolsCtrl.updateTool(
        existing: widget.existingTool!,
        title: _titleController.text,
        description: _descriptionController.text,
        category: _category,
        condition: _condition,
        maxBorrowDays: _maxBorrowDays,
        newImageFile: _pickedFile,
        removeImage: _removeExistingImage,
      );
    } else {
      ok = await toolsCtrl.createTool(
        owner: profile,
        title: _titleController.text,
        description: _descriptionController.text,
        category: _category,
        condition: _condition,
        maxBorrowDays: _maxBorrowDays,
        imageFile: _pickedFile,
      );
    }

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Tool updated!'
                : 'Tool shared with ${profile.neighborhood}!',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } else if (toolsCtrl.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(toolsCtrl.error!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<ToolsController>().saving;
    final existingUrl =
        _removeExistingImage ? null : widget.existingTool?.imageUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Tool' : 'Share a Tool'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: saving ? null : _showImageSourcePicker,
                  child: Container(
                    height: 210,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _pickedBytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(_pickedBytes!, fit: BoxFit.cover),
                              _changePhotoOverlay(),
                            ],
                          )
                        : (existingUrl != null && existingUrl.isNotEmpty)
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  ToolImage(imageUrl: existingUrl, height: 210),
                                  _changePhotoOverlay(),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.add_a_photo_outlined,
                                      color: AppColors.primary,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Add a photo of your tool',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Tap to take a photo or choose from gallery',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tool Name',
                    hintText: 'e.g. DeWalt 20V Cordless Drill',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 2) {
                      return 'Enter a name for the tool';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description & Tips',
                    hintText:
                        'Describe what is included (battery, bits, bag) and any care instructions.',
                    alignLabelWithHint: true,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 5) {
                      return 'Add a short description (at least 5 characters)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ToolConstants.categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: 18),
                const Text(
                  'Condition',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ToolConstants.conditions.map((cond) {
                    final selected = _condition == cond;
                    return ChoiceChip(
                      label: Text(cond),
                      selected: selected,
                      onSelected: (_) => setState(() => _condition = cond),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Maximum borrow time',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '$_maxBorrowDays day${_maxBorrowDays == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _maxBorrowDays.toDouble(),
                  min: 1,
                  max: 30,
                  divisions: 29,
                  activeColor: AppColors.primary,
                  onChanged: (val) =>
                      setState(() => _maxBorrowDays = val.round()),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ToolConstants.quickBorrowDays.map((d) {
                    return ChoiceChip(
                      label: Text('${d}d'),
                      selected: _maxBorrowDays == d,
                      onSelected: (_) => setState(() => _maxBorrowDays = d),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: saving ? null : _save,
                  child: saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.3,
                            color: Colors.white,
                          ),
                        )
                      : Text(widget.isEditing ? 'Save Changes' : 'Publish Tool'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _changePhotoOverlay() {
    return Positioned(
      right: 12,
      bottom: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.textPrimary.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_rounded, size: 14, color: Colors.white),
            SizedBox(width: 5),
            Text(
              'Change photo',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
