import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:mhike_app/screen/sign_in_screen.dart';
import 'package:mhike_app/service/user_auth.dart';

import '../models/m_hike.dart';
import '../service/database/database_service.dart';
import '../service/get_x/get_x.dart';
import 'add_hike_screen.dart';
import 'detail_hike.dart';
import 'hike_screen.dart';
import 'search_hike_screen.dart';
import 'setting.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // --- controllers & state ---
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final UserDataController userDataController = Get.put(UserDataController());

  final TextEditingController _textEditingControllerName =
  TextEditingController();
  final TextEditingController _textEditingControllerLocation =
  TextEditingController();
  final TextEditingController textEditingControllerLength =
  TextEditingController();
  final TextEditingController _textEditingControllerDescription =
  TextEditingController();

  bool _selectedValueParkingAvailable = true;
  int _selectedValue = 1;
  String nameSearch = "";
  int _totalHikes = 0;
  int _selectedTabIndex = 0;

  final user = FirebaseAuth.instance.currentUser;
  final DatabaseService _databaseService = DatabaseService();

  // --- palette ---
  static const Color pageBackground = Color(0xFFF6F1DE);
  static const Color primary = Color(0xFF41B75B);
  static const Color cardDarkGreen = Color(0xFF2E7D32);
  static const Color titleBlue = Color(0xFF15418C);

  @override
  void dispose() {
    _textEditingControllerName.dispose();
    _textEditingControllerLocation.dispose();
    textEditingControllerLength.dispose();
    _textEditingControllerDescription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print(userDataController.getX());
    return Localizations(
      locale: const Locale('en', 'US'),
      delegates: const <LocalizationsDelegate<dynamic>>[
        DefaultWidgetsLocalizations.delegate,
        DefaultMaterialLocalizations.delegate,
      ],
      child: GestureDetector(
        onTap: () => AuthService().hideKeyBoard(),
        child: Scaffold(
          backgroundColor: pageBackground,
          resizeToAvoidBottomInset: false,
          appBar: _appBar(),
          body: SafeArea(
            child: Column(
              children: [
                _headerSection(),
                const SizedBox(height: 8),
                Expanded(child: _messagesListView()),
              ],
            ),
          ),
          bottomNavigationBar: _buildGlassBottomNavBar(),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      elevation: 0,
      automaticallyImplyLeading: false,
      backgroundColor: primary,
      centerTitle: true,
      toolbarHeight: 80,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
                image: const DecorationImage(
                  image: AssetImage("assets/images/logo.png"),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "M-Hike",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "Your Hiking Companion",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        PopupMenuButton<int>(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onSelected: (value) async {
            if (value == 1) {
              // Settings
              if (!mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AccountPage(),
                ),
              );
            } else if (value == 2) {
              // Logout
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
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem<int>(
              value: 1,
              child: Row(
                children: const [
                  Icon(Icons.settings),
                  SizedBox(width: 8),
                  Text("Setting"),
                ],
              ),
            ),
            PopupMenuItem<int>(
              value: 2,
              child: Row(
                children: const [
                  Icon(Icons.logout),
                  SizedBox(width: 8),
                  Text("Logout"),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
      ],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(24),
        ),
      ),
    );
  }

  Widget _headerSection() {
    final email = user?.email ?? "";
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Welcome back,",
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      email,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  title: "Total Hikes",
                  count: _totalHikes,
                  image: const AssetImage("assets/images/Rectangle 182.png"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  title: "Observations",
                  count: 3,
                  image: const AssetImage("assets/images/Rectangle 183.png"),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _displayTextInputDialog,
                  child: const Text(
                    "+ Add Hike",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2959C6),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SearchHikeScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.search),
                  label: const Text(
                    "Search",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    side: const BorderSide(color: Colors.white),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {},
                  icon: const Icon(Icons.remove_red_eye_outlined),
                  label: const Text(
                    "Observations",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _messagesListView() {
    return SizedBox(
      width: MediaQuery.sizeOf(context).width,
      child: StreamBuilder(
        stream:_databaseService.getfind('createdAccount', '${user?.email}'),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          var docs = snapshot.data?.docs;
          
          List<dynamic>? filteredDocs = docs
              ?.where((doc) =>
              doc!["name"]
                  .toString()
                  .toLowerCase()
                  .startsWith(nameSearch.toLowerCase()))
              .toList();
          final int total = docs?.length ?? 0;
          if (total != _totalHikes) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  _totalHikes = total;
                });
              }
            });
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: (filteredDocs?.length ?? 0) + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(top: 8, bottom: 12),
                  child: Text(
                    "Recent Hikes",
                    style: TextStyle(
                      color: titleBlue,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }

              final int itemIndex = index - 1;
              var todo = filteredDocs?[itemIndex];
              String docId = todo.id;
              final String name = todo?["name"];
              final String location = todo?["locationOfHike"];
              final int length = todo?["lengthOfHike"];
              final String level = todo?["description"];
              final bool parking = todo?["parkingAvailable"];
              final String? imageBase64 = todo?["imageBase64"];

              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailHikePage(
                      id: docId,
                      name: todo?["name"],
                      locationOfHike: todo?["locationOfHike"],
                      lengthOfHike: todo?["lengthOfHike"],
                      description: todo?["description"],
                      levelOfHike: todo?["levelOfHike"],
                      date: todo?["date"],
                      parkingAvailable: todo?["parkingAvailable"],
                      createdAccount: todo?["createdAccount"],
                      imageBase64: imageBase64,
                    ),
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                        child: _buildHikeImage(
                          imageBase64: imageBase64,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              location,
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,     
                              runSpacing: 8,
                              children: [
                                _chipTag(
                                  label: level,
                                  background: const Color(0xFFE1F5E0),
                                  textColor: const Color(0xFF2E7D32),
                                ),
                                const SizedBox(width: 8),
                                _chipTag(
                                  label: "${length} m",
                                  background: const Color(0xFFE3EDFF),
                                  textColor: const Color(0xFF2959C6),
                                ),
                                const SizedBox(width: 8),
                                _chipTag(
                                  label: DateFormat("dd/MM/yyyy")
                                      .format(todo?["date"].toDate()),
                                  background: const Color(0xFFF0F2F5),
                                  textColor: Colors.black54,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  parking
                                      ? Icons.local_parking
                                      : Icons.local_parking_sharp,
                                  size: 18,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  parking
                                      ? "Parking available"
                                      : "No parking",
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }


  void _displayTextInputDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddHikeScreen(),
      ),
    );
  }

  Widget _statCard({
    required String title,
    required int count,
    required ImageProvider image,
  }) {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(
          image: image,
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.25),
            BlendMode.darken,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    "$count",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipTag({
    required String label,
    required Color background,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildHikeImage({
    String? imageBase64,
  }) {
    Widget placeholder = Container(
      height: 140,
      width: double.infinity,
      color: const Color(0xFFE0E0E0),
      child: const Icon(
        Icons.landscape_rounded,
        color: Colors.white70,
        size: 40,
      ),
    );

    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(imageBase64);
        return Image.memory(
          bytes,
          height: 140,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } catch (_) {
        return placeholder;
      }
    }

    return placeholder;
  }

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
    final Color activeColor = primary;

    return GestureDetector(
      onTap: () {
        if (_selectedTabIndex == index && index == 0) {
          return;
        }
        setState(() {
          _selectedTabIndex = index;
        });
        if (index == 0) {
          // Home – đã ở đây
        } else if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HikeScreen()),
          );
        } else if (index == 2) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SearchHikeScreen()),
          );
        } else if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AccountPage()),
          );
        }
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
