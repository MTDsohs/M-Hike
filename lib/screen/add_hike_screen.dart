import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/m_hike.dart';
import '../service/database/database_service.dart';

class AddHikeScreen extends StatefulWidget {
  final Todo? initialTodo;
  final String? todoId;

  const AddHikeScreen({
    super.key,
    this.initialTodo,
    this.todoId,
  });

  @override
  State<AddHikeScreen> createState() => _AddHikeScreenState();
}

class _AddHikeScreenState extends State<AddHikeScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  final DatabaseService _databaseService = DatabaseService();

  DateTime? _selectedDate;
  String? _selectedDifficulty;
  bool _parkingAvailable = false;
  bool _isSaving = false;

  // Ảnh được chọn
  String? _imageBase64;
  Uint8List? _imagePreviewBytes;

  // palette
  static const Color pageBackground = Color(0xFFF6F1DE);
  static const Color primary = Color(0xFF41B75B);
  static const Color titleBlue = Color(0xFF15418C);

  int _selectedTabIndex = 0; // bottom nav: Home đang được chọn

  @override
  void initState() {
    super.initState();
    // nếu là edit, prefill dữ liệu
    final todo = widget.initialTodo;
    if (todo != null) {
      _nameController.text = todo.name;
      _locationController.text = todo.locationOfHike;
      // length lưu theo mét -> hiển thị km
      if (todo.lengthOfHike > 0) {
        final km = todo.lengthOfHike / 1000.0;
        _lengthController.text = km.toStringAsFixed(1);
      }
      _descriptionController.text = todo.description;
      _selectedDate = todo.date.toDate();
      _parkingAvailable = todo.parkingAvailable;
      _selectedDifficulty = _levelToDifficulty(todo.levelOfHike);
      _imageBase64 = todo.imageBase64;
      if (_imageBase64 != null && _imageBase64!.isNotEmpty) {
        try {
          _imagePreviewBytes = base64Decode(_imageBase64!);
        } catch (_) {
          _imagePreviewBytes = null;
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _lengthController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.todoId == null ? "Add New Hike" : "Edit Hike",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Center(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Hike Details",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: titleBlue,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Hike name
                      _buildLabel("Hike name", requiredField: true),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _nameController,
                        hintText: "e.g. Mountain Peak Trail",
                        keyboardType: TextInputType.text,
                        validatorMessage: "Please enter hike name",
                      ),
                      const SizedBox(height: 14),

                      // Location
                      _buildLabel("Location", requiredField: true),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _locationController,
                        hintText: "e.g. Rocky Mountains, CO",
                        keyboardType: TextInputType.text,
                        validatorMessage: "Please enter location",
                      ),
                      const SizedBox(height: 14),

                      // Date
                      _buildLabel("Date", requiredField: true),
                      const SizedBox(height: 6),
                      _buildDateField(),
                      const SizedBox(height: 14),

                      // Difficulty
                      _buildLabel("Difficulty", requiredField: true),
                      const SizedBox(height: 6),
                      _buildDifficultyDropdown(),
                      const SizedBox(height: 14),

                      // Length (km)
                      _buildLabel("Length (km)", requiredField: false),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _lengthController,
                        hintText: "e.g. 12.5 km",
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        validatorMessage: null,
                      ),
                      const SizedBox(height: 14),

                      // Parking
                      _buildLabel("Parking Available", requiredField: false),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Parking Available",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                          Switch.adaptive(
                            value: _parkingAvailable,
                            activeColor: primary,
                            onChanged: (val) {
                              setState(() {
                                _parkingAvailable = val;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Image picker
                      _buildLabel("Photo", requiredField: false),
                      const SizedBox(height: 6),
                      _buildImagePicker(),
                      const SizedBox(height: 14),

                      // Description
                      _buildLabel("Description", requiredField: false),
                      const SizedBox(height: 6),
                      _buildDescriptionField(),

                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed:
                                  _isSaving ? null : () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                side: const BorderSide(
                                  color: Color(0xFFCBCBCB),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                backgroundColor: Colors.white,
                              ),
                              child: const Text(
                                "Cancel",
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _submitAddHike,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation(Colors.white),
                                      ),
                                    )
                                  : const Text(
                                      "Add Hike",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildGlassBottomNavBar(),
    );
  }

  // -------- UI helpers --------

  Widget _buildLabel(String label, {required bool requiredField}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: titleBlue,
          ),
        ),
        if (requiredField)
          const Text(
            " *",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.red,
            ),
          ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required TextInputType keyboardType,
    String? validatorMessage,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validatorMessage == null
          ? null
          : (value) =>
              value == null || value.trim().isEmpty ? validatorMessage : null,
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFFD7EDC8),
        hintText: hintText,
        hintStyle: const TextStyle(
          color: Colors.black54,
          fontSize: 14,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      maxLines: 4,
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFFD7EDC8),
        hintText: "Describe your hike experience…",
        hintStyle: const TextStyle(
          color: Colors.black54,
          fontSize: 14,
        ),
        alignLabelWithHint: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildDateField() {
    final String label = _selectedDate == null
        ? ""
        : "${_selectedDate!.day.toString().padLeft(2, '0')}/"
            "${_selectedDate!.month.toString().padLeft(2, '0')}/"
            "${_selectedDate!.year}";

    return InkWell(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFD7EDC8),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _selectedDate == null ? "" : label,
              style: TextStyle(
                color: _selectedDate == null
                    ? Colors.black45
                    : Colors.black87,
                fontSize: 14,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyDropdown() {
    const difficulties = ["Easy", "Moderate", "Hard", "Extreme"];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFD7EDC8),
        borderRadius: BorderRadius.circular(24),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedDifficulty,
          hint: const Text(
            "Select difficulty",
            style: TextStyle(color: Colors.black54),
          ),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          borderRadius: BorderRadius.circular(16),
          items: difficulties.map((value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                decoration: BoxDecoration(
                  color: _selectedDifficulty == value
                      ? const Color(0xFFFFE0B2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(value),
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedDifficulty = value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return InkWell(
      onTap: _pickImage,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFD7EDC8),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _imagePreviewBytes == null
                  ? const Icon(
                      Icons.add_a_photo_outlined,
                      color: Colors.black54,
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        _imagePreviewBytes!,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Tap to select image",
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------- Actions --------

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // chọn ảnh + convert base64
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? file =
        await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40, // nén mạnh hơn để giảm kích thước
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    String base64 = base64Encode(bytes);

    // Firestore giới hạn ~1MB cho 1 field string
    const int maxBase64Length = 1000000;
    if (base64.length > maxBase64Length) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Image is too large. Please choose a smaller image.',
            ),
          ),
        );
      }
      setState(() {
        _imagePreviewBytes = null;
        _imageBase64 = null;
      });
      return;
    }

    setState(() {
      _imagePreviewBytes = bytes;
      _imageBase64 = base64;
    });
  } 

  int _difficultyToLevel(String difficulty) {
    switch (difficulty) {
      case "Easy":
        return 1;
      case "Moderate":
        return 2;
      case "Hard":
        return 3;
      case "Extreme":
        return 4;
      default:
        return 1;
    }
  }

  String _levelToDifficulty(int level) {
    switch (level) {
      case 1:
        return "Easy";
      case 2:
        return "Moderate";
      case 3:
        return "Hard";
      case 4:
        return "Extreme";
      default:
        return "Easy";
    }
  }

  Future<void> _submitAddHike() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date')),
      );
      return;
    }
    if (_selectedDifficulty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select difficulty')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // không dùng Firebase Storage, lưu trực tiếp base64 vào Firestore
      final user = FirebaseAuth.instance.currentUser;

      double? lengthKm;
      int lengthMeters = 0;
      if (_lengthController.text.trim().isNotEmpty) {
        lengthKm = double.tryParse(
            _lengthController.text.trim().replaceAll(",", "."));
        if (lengthKm != null) {
          lengthMeters = (lengthKm * 1000).round();
        }
      }

      final todo = Todo(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        locationOfHike: _locationController.text.trim(),
        levelOfHike: _difficultyToLevel(_selectedDifficulty!),
        lengthOfHike: lengthMeters,
        date: Timestamp.fromDate(_selectedDate!),
        parkingAvailable: _parkingAvailable,
        createdAccount: user?.email ?? "",
        imageBase64: _imageBase64,
      );
      if (widget.todoId == null) {
        await _databaseService.addTodo(todo);
      } else {
        await _databaseService.updateTodo(widget.todoId!, todo);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.todoId == null
                ? 'Add hike successfully'
                : 'Update hike successfully',
          ),
        ),
      );

      // clear form
      if (widget.todoId == null) {
        _formKey.currentState?.reset();
        _nameController.clear();
        _locationController.clear();
        _lengthController.clear();
        _descriptionController.clear();
        setState(() {
          _selectedDate = null;
          _selectedDifficulty = null;
          _parkingAvailable = false;
          _imageBase64 = null;
          _imagePreviewBytes = null;
        });
      }

      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding hike: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // -------- bottom nav glassmorphism --------

  Widget _buildGlassBottomNavBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.3),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withOpacity(0.7),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(Icons.home_rounded, "Home", 0),
                _navItem(Icons.landscape_rounded, "Hike", 1),
                _navItem(Icons.search_rounded, "Search", 2),
                _navItem(Icons.person_rounded, "Profile", 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final bool isActive = _selectedTabIndex == index;
    const Color activeColor = primary;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
        // TODO: điều hướng sang các page khác nếu có
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 24,
            color: isActive ? activeColor : Colors.black54,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              color: isActive ? activeColor : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
