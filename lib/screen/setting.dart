import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../service/get_x/get_x.dart';
import '../service/user_auth.dart';
import 'home_screen.dart';
import 'hike_screen.dart';
import 'search_hike_screen.dart';
import 'sign_in_screen.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final UserDataController userDataController = Get.put(UserDataController());
  final User? _user = FirebaseAuth.instance.currentUser;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();

  Uint8List? _img;
  bool _isSavingProfile = false;
  bool _isChangingPassword = false;
  bool _obscureOld = true;
  bool _obscureNew = true;

  /// palette (match mock)
  static const Color primaryGreen = Color(0xFF2E7D32); // stats & sign out
  static const Color bioBlue = Color(0xFF1957B3);
  static const Color locGreen = Color(0xFF2E7D32);
  static const Color titleBlue = Color(0xFF15418C);
  static const Color fieldBg = Color(0xFFF3F4F6);
  static const Color pageBackground = Color(0xFFF6F1DE);
  static const Color avatarOrange = Color(0xFFFFA64D);
  static const Color bottomNavActiveRed = Color(0xFFE53935);

  int _selectedTabIndex = 3; // Profile tab

  @override
  void initState() {
    super.initState();
    _nameController.text = _user?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _selectImage() async {
    Uint8List img = await AuthService().pickImage(ImageSource.gallery);
    setState(() {
      _img = img;
      userDataController.setX(img);
    });
  }

  Future<void> _saveProfile() async {
    if (_user == null) return;
    setState(() {
      _isSavingProfile = true;
    });
    try {
      final newName = _nameController.text.trim();
      if (newName.isNotEmpty) {
        await _user.updateDisplayName(newName);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingProfile = false;
        });
      }
    }
  }

  Future<void> _changePassword() async {
    if (_user == null) return;
    final oldPass = _oldPasswordController.text;
    final newPass = _newPasswordController.text;

    if (oldPass.isEmpty || newPass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill both password fields')),
      );
      return;
    }
    if (newPass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('New password should be at least 6 characters')),
      );
      return;
    }

    setState(() {
      _isChangingPassword = true;
    });

    try {
      final email = _user.email!;
      final cred = EmailAuthProvider.credential(
        email: email,
        password: oldPass,
      );
      await _user.reauthenticateWithCredential(cred);
      await _user.updatePassword(newPass);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed successfully')),
      );
      _oldPasswordController.clear();
      _newPasswordController.clear();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String msg = 'Failed to change password';
      if (e.code == 'wrong-password') {
        msg = 'Old password is incorrect';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to change password: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isChangingPassword = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: GestureDetector(
        onTap: () => AuthService().hideKeyBoard(),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: _buildBodyContent(context),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  // ===== HEADER (mountain + avatar) =====

  Widget _buildHeader() {
    final displayName = _nameController.text.isNotEmpty
        ? _nameController.text
        : (_user?.displayName ?? _user?.email ?? '');
    final initials = _buildInitials(displayName);

    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/Rectangle 182.png',
                    fit: BoxFit.cover,
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 60,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            pageBackground,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildAvatar(initials),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String initials) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GetBuilder<UserDataController>(
          builder: (controller) {
            final Uint8List? imageData = _img ?? controller.getX();
            if (imageData != null) {
              return const CircleAvatar(
                radius: 52,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: null, // replaced below dynamically
                ),
              );
            } else {
              return CircleAvatar(
                radius: 52,
                backgroundColor: avatarOrange,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              );
            }
          },
        ),
        // nếu có ảnh thì thay MemoryImage (để không tạo 2 CircleAvatar trong GetBuilder)
        Positioned.fill(
          child: GetBuilder<UserDataController>(
            builder: (controller) {
              final Uint8List? imageData = _img ?? controller.getX();
              if (imageData == null) return const SizedBox.shrink();
              return CircleAvatar(
                radius: 52,
                backgroundImage: MemoryImage(imageData),
              );
            },
          ),
        ),
        Positioned(
          bottom: -2,
          right: -2,
          child: InkWell(
            onTap: _selectImage,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                size: 18,
                color: primaryGreen,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _buildInitials(String nameOrEmail) {
    final parts = nameOrEmail.trim().split(' ');
    if (parts.length >= 2) {
      final first = parts[0].isNotEmpty ? parts[0][0] : '';
      final second = parts[1].isNotEmpty ? parts[1][0] : '';
      return (first + second).toUpperCase();
    }
    if (nameOrEmail.contains('@')) {
      return nameOrEmail.substring(0, 2).toUpperCase();
    }
    if (nameOrEmail.length >= 2) {
      return nameOrEmail.substring(0, 2).toUpperCase();
    }
    return nameOrEmail.isNotEmpty ? nameOrEmail[0].toUpperCase() : 'JD';
  }

  // ===== BODY =====

  Widget _buildBodyContent(BuildContext context) {
    final displayName = _nameController.text.isNotEmpty
        ? _nameController.text
        : (_user?.displayName ?? 'John Doe');
    final email = _user?.email ?? 'john.doe@example.com';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildBioLocationCard(),
        const SizedBox(height: 16),
        Text(
          displayName,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              email,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
              ),
              onPressed: _showEditNameSheet,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildStatsRow(),
        const SizedBox(height: 16),
        _buildCameraButton(),
        const SizedBox(height: 16),
        _buildManagementCard(context),
        const SizedBox(height: 16),
        _buildSignOutButton(context),
      ],
    );
  }

  Widget _buildBioLocationCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children:[
                Row(
                  children: [
                    Icon(Icons.menu_book_outlined,
                        size: 18, color: bioBlue),
                    SizedBox(width: 6),
                    Text(
                      "Biography",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: bioBlue,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  "Passionate hiker and nature enthusiast",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 18, color: locGreen),
                    SizedBox(width: 6),
                    Text(
                      "Location",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: locGreen,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  "Colorado, USA",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final email = _user?.email;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: email == null
                  ? null
                  : FirebaseFirestore.instance
                  .collection('mhike_database')
                  .where('createdAccount', isEqualTo: email)
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return _statItem(count.toString(), "Hikes");
              },
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('observations')
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return _statItem(count.toString(), "Observations");
              },
            ),
          ),
          _verticalDivider(),
          const Expanded(
            child: _StaticStatItem(value: "0", label: "Photos"),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: primaryGreen.withOpacity(0.4),
    );
  }

  Widget _statItem(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: primaryGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: titleBlue,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// dùng cho Photos (không stream)
  // ignore: unused_element
  Widget _staticStatItem(String value, String label) =>
      const _StaticStatItem(value: "0", label: "Photos");

  Widget _buildCameraButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _selectImage,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          side: BorderSide(color: Colors.grey.shade300),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        ),
        icon: const Icon(Icons.photo_camera_back_outlined),
        label: const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            "Camera/Gallery",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManagementCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            "Management",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: titleBlue,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                        Text('Reset All Data feature coming soon'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    "Reset All Data",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    showAboutDialog(
                      context: context,
                      applicationName: "M-Hike",
                      applicationVersion: "1.0.0",
                      children: const [
                        Text(
                          "Track your hikes and observations in nature.",
                        ),
                      ],
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    "App Information",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showChangePasswordSheet,
              child: const Text(
                "Change password",
                style: TextStyle(
                  fontSize: 13,
                  color: titleBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignOutButton(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 180,
        child: ElevatedButton.icon(
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            Get.delete<UserDataController>();
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => const SignInScreen(),
              ),
                  (route) => false,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          ),
          icon: const Icon(Icons.logout, size: 18),
          label: const Text(
            "Sign Out",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  // ===== BOTTOM SHEETS (name + password) giữ nguyên logic, chỉ đổi màu theo palette =====

  void _showEditNameSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Edit name",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: titleBlue,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: "Your full name",
                    prefixIcon: const Icon(Icons.person_outline),
                    filled: true,
                    fillColor: fieldBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSavingProfile
                        ? null
                        : () async {
                      await _saveProfile();
                      if (mounted) {
                        Navigator.pop(sheetContext);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isSavingProfile
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      "Save",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showChangePasswordSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Change password",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: titleBlue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _oldPasswordController,
                      obscureText: _obscureOld,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        filled: true,
                        fillColor: fieldBg,
                        hintText: "Current password",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureOld
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setSheetState(() {
                              _obscureOld = !_obscureOld;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _newPasswordController,
                      obscureText: _obscureNew,
                      decoration: InputDecoration(
                        prefixIcon:
                        const Icon(Icons.lock_reset_outlined),
                        filled: true,
                        fillColor: fieldBg,
                        hintText: "New password",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureNew
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setSheetState(() {
                              _obscureNew = !_obscureNew;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isChangingPassword
                            ? null
                            : () async {
                          await _changePassword();
                          if (mounted) {
                            Navigator.pop(sheetContext);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: primaryGreen),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding:
                          const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: _isChangingPassword
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: primaryGreen,
                          ),
                        )
                            : const Text(
                          "Change password",
                          style: TextStyle(
                            color: primaryGreen,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ===== BOTTOM NAV BAR (giống mock) =====

  Widget _buildBottomNavBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.home_rounded, "Home", 0),
              _navItem(Icons.view_list_rounded, "Hike", 1),
              _navItem(Icons.search_rounded, "Search", 2),
              _navItem(Icons.person_rounded, "Profile", 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final bool isActive = _selectedTabIndex == index;

    return GestureDetector(
      onTap: () {
        if (_selectedTabIndex == index) return;
        setState(() {
          _selectedTabIndex = index;
        });

        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        } else if (index == 1) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HikeScreen()),
          );
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const SearchHikeScreen()),
          );
        } else if (index == 3) {
          // stay here
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 22,
            color: isActive ? bottomNavActiveRed : Colors.black87,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color: isActive ? bottomNavActiveRed : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

/// Stateless helper cho Photos (dùng vertical divider chung)
class _StaticStatItem extends StatelessWidget {
  final String value;
  final String label;

  const _StaticStatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          "0",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: _AccountPageState.primaryGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: _AccountPageState.titleBlue,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
