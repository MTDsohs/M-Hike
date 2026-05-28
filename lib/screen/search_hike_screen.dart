import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/m_hike.dart';
import '../service/database/database_service.dart';
import 'detail_hike.dart';
import 'hike_screen.dart';
import 'home_screen.dart';
import 'setting.dart';

class SearchHikeScreen extends StatefulWidget {
  const SearchHikeScreen({super.key});

  @override
  State<SearchHikeScreen> createState() => _SearchHikeScreenState();
}

class _SearchHikeScreenState extends State<SearchHikeScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minLengthController =
      TextEditingController(text: '0');
  final TextEditingController _maxLengthController =
      TextEditingController(text: '100');

  String _searchText = "";
  int _selectedTabIndex = 2; // Search tab
  String _difficultyFilterLabel = 'Any difficulty';
  double? _minKm;
  double? _maxKm;

  static const Color pageBackground = Color(0xFFF6F1DE);
  static const Color primary = Color(0xFF41B75B);
  static const Color titleBlue = Color(0xFF15418C);
  static const Color searchButtonBlue = Color(0xFF00AEEF);

  @override
  void dispose() {
    _searchController.dispose();
    _minLengthController.dispose();
    _maxLengthController.dispose();
    super.dispose();
  }

  void _onSearch() {
    setState(() {
      _searchText = _searchController.text.trim().toLowerCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchCard(),
            const SizedBox(height: 8),
            Expanded(child: _buildResultsList()),
          ],
        ),
      ),
      bottomNavigationBar: _buildGlassBottomNavBar(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: primary,
      toolbarHeight: 80,
      centerTitle: false,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Search Hikes",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 2),
          Text(
            "Find your perfect trail",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(24),
        ),
      ),
    );
  }

  Widget _buildSearchCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: const InputDecoration(
                              hintText: "Search by name, location...",
                              border: InputBorder.none,
                            ),
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _onSearch(),
                          ),
                        ),
                        GestureDetector(
                          onTap: _openFilterSheet,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              size: 18,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: searchButtonBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: _onSearch,
                child: const Text(
                  "Search",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openFilterSheet() {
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
                    Row(
                      children: [
                        const Expanded(
                          child: Center(
                            child: Text(
                              "Filter Options",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: titleBlue,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Difficulty",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFC4E8B5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _difficultyFilterLabel,
                          icon: const Icon(Icons.keyboard_arrow_down),
                          items: const [
                            DropdownMenuItem(
                              value: 'Any difficulty',
                              child: Text('Any difficulty'),
                            ),
                            DropdownMenuItem(
                              value: 'Easy',
                              child: Text('Easy'),
                            ),
                            DropdownMenuItem(
                              value: 'Moderate',
                              child: Text('Moderate'),
                            ),
                            DropdownMenuItem(
                              value: 'Hard',
                              child: Text('Hard'),
                            ),
                            DropdownMenuItem(
                              value: 'Extreme',
                              child: Text('Extreme'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setSheetState(() {
                              _difficultyFilterLabel = value;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Minimum Length (km)",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _minLengthController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFC4E8B5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Maximum Length (km)",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _maxLengthController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFC4E8B5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            onPressed: () {
                              final minText =
                                  _minLengthController.text.trim();
                              final maxText =
                                  _maxLengthController.text.trim();
                              double? minKm;
                              double? maxKm;
                              if (minText.isNotEmpty) {
                                minKm = double.tryParse(minText);
                              }
                              if (maxText.isNotEmpty) {
                                maxKm = double.tryParse(maxText);
                              }

                              setState(() {
                                _minKm = minKm;
                                _maxKm = maxKm;
                              });
                              Navigator.pop(sheetContext);
                            },
                            child: const Text(
                              "Confirm",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            onPressed: () {
                              setState(() {
                                _difficultyFilterLabel = 'Any difficulty';
                                _minKm = null;
                                _maxKm = null;
                                _minLengthController.text = '0';
                                _maxLengthController.text = '100';
                              });
                              Navigator.pop(sheetContext);
                            },
                            child: const Text(
                              "Clear Filters",
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildResultsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _databaseService.getTodos(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              "No hikes found.",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        final docs = snapshot.data!.docs;
        final email = _auth.currentUser?.email;
        final query = _searchText;
        final minKm = _minKm;
        final maxKm = _maxKm;
        final diffLabel = _difficultyFilterLabel;

        int? mapDifficultyLabelToLevel(String label) {
          switch (label) {
            case 'Easy':
              return 1;
            case 'Moderate':
              return 2;
            case 'Hard':
              return 3;
            case 'Extreme':
              return 4;
            default:
              return null;
          }
        }

        final int? diffLevel = mapDifficultyLabelToLevel(diffLabel);

        final filtered = docs.where((doc) {
          final todo = doc.data() as Todo;

          // chỉ hiển thị hike của user hiện tại
          if (email != null && todo.createdAccount != email) {
            return false;
          }

          // text search theo name & location
          if (query.isNotEmpty) {
            final name = todo.name.toLowerCase();
            final location = todo.locationOfHike.toLowerCase();
            if (!name.contains(query) && !location.contains(query)) {
              return false;
            }
          }

          // difficulty filter
          if (diffLevel != null && todo.levelOfHike != diffLevel) {
            return false;
          }

          // length filter (km)
          final lengthKm = todo.lengthOfHike / 1000.0;
          if (minKm != null && lengthKm < minKm) {
            return false;
          }
          if (maxKm != null && lengthKm > maxKm) {
            return false;
          }

          return true;
        }).toList();

        if (filtered.isEmpty) {
          return const Center(
            child: Text(
              "No hikes match your search.",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final doc = filtered[index];
            return _buildHikeCard(doc);
          },
        );
      },
    );
  }

  Widget _buildHikeCard(QueryDocumentSnapshot doc) {
    final todo = doc.data() as Todo;

    final String id = doc.id;
    final String name = todo.name;
    final String location = todo.locationOfHike;
    final Timestamp ts = todo.date;
    final DateTime date = ts.toDate();
    final int level = todo.levelOfHike;
    final int lengthMeters = todo.lengthOfHike;
    final bool parking = todo.parkingAvailable;
    final String? imageBase64 = todo.imageBase64;
    final String description = todo.description;
    final String createdAccount = todo.createdAccount;

    final double lengthKm = lengthMeters / 1000.0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailHikePage(
              id: id,
              name: name,
              description: description,
              locationOfHike: location,
              levelOfHike: level,
              lengthOfHike: lengthMeters,
              date: ts,
              parkingAvailable: parking,
              createdAccount: createdAccount,
              imageBase64: imageBase64,
            ),
          ),
        );
      },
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
              child: _buildHikeImage(imageBase64: imageBase64),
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
                        label: "Level $level",
                        background: const Color(0xFFE1F5E0),
                        textColor: const Color(0xFF2E7D32),
                      ),
                      _chipTag(
                        label: "${lengthKm.toStringAsFixed(1)} km",
                        background: const Color(0xFFE3EDFF),
                        textColor: const Color(0xFF2959C6),
                      ),
                      _chipTag(
                        label: DateFormat("dd/MM/yyyy").format(date),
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
                        parking ? "Parking available" : "No parking",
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
  }

  Widget _buildHikeImage({String? imageBase64}) {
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
        if (_selectedTabIndex == index && index == 2) {
          // already on Search
          return;
        }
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
        } else if (index == 3) {
          Navigator.pushReplacement(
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
