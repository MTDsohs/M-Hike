import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/m_hike.dart';
import '../service/database/database_service.dart';
import 'add_hike_screen.dart';
import 'detail_hike.dart';
import 'home_screen.dart';
import 'search_hike_screen.dart';
import 'setting.dart';

class HikeScreen extends StatefulWidget {
  const HikeScreen({super.key});

  @override
  State<HikeScreen> createState() => _HikeScreenState();
}

class _HikeScreenState extends State<HikeScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final user = FirebaseAuth.instance.currentUser;

  int _totalHikes = 0;
  int _selectedTabIndex = 1; // Hike tab

  static const Color pageBackground = Color(0xFFF6F1DE);
  static const Color primary = Color(0xFF41B75B);
  static const Color titleBlue = Color(0xFF15418C);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: primary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          "My Hikes",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
              child: Text(
                "$_totalHikes Total hikes",
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _databaseService.getfind(
                  'createdAccount',
                  '${user?.email}',
                ),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final docs = snapshot.data!.docs;
                  _totalHikes = docs.length;

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text("No hikes yet."),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      return _buildHikeCard(doc);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildGlassBottomNavBar(),
    );
  }

  Widget _buildHikeCard(QueryDocumentSnapshot doc) {
    // do CollectionReference đã dùng withConverter<Todo>,
    // nên data() thực chất trả về Todo, không phải Map.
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

    final String difficultyLabel = _levelToDifficulty(level);
    final Color difficultyColor = _difficultyColor(level);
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15418C),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 18,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.date_range,
                        size: 18,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat("dd/MM/yyyy").format(date),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _chip(
                        label: difficultyLabel,
                        bgColor: difficultyColor.withOpacity(0.2),
                        textColor: difficultyColor,
                      ),
                      const SizedBox(width: 8),
                      _chip(
                        label:
                            "${lengthKm.toStringAsFixed(1)} km",
                        bgColor: const Color(0xFFE3EDFF),
                        textColor: const Color(0xFF2959C6),
                      ),
                      const SizedBox(width: 8),
                      _chip(
                        label:
                            parking ? "Parking" : "No Parking",
                        bgColor: parking
                            ? const Color(0xFFFFF2CC)
                            : const Color(0xFFE0E0E0),
                        textColor: Colors.orange.shade700,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final todo = Todo(
                              name: name,
                              description: description,
                              locationOfHike: location,
                              levelOfHike: level,
                              lengthOfHike: lengthMeters,
                              date: ts,
                              parkingAvailable: parking,
                              createdAccount: createdAccount,
                              imageBase64: imageBase64,
                            );
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddHikeScreen(
                                  initialTodo: todo,
                                  todoId: id,
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            side: const BorderSide(
                              color: Color(0xFFB0B0B0),
                            ),
                            backgroundColor:
                                const Color(0xFFE0E0E0),
                          ),
                          icon: const Icon(
                            Icons.edit,
                            size: 16,
                            color: Colors.black87,
                          ),
                          label: const Text(
                            "Edit",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _onDeleteHike(id),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            backgroundColor:
                                const Color(0xFFE53935),
                          ),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            "Delete",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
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

  Future<void> _onDeleteHike(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Delete this hike?",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: titleBlue,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'This will permanently delete this hike and all its observations. This action cannot be undone.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text(
                    "Delete",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (confirm != true) return;

    try {
      // Xóa tất cả observations thuộc hike này
      final obsSnapshot = await FirebaseFirestore.instance
          .collection('observations')
          .where('hikeId', isEqualTo: id)
          .get();
      for (final doc in obsSnapshot.docs) {
        await doc.reference.delete();
      }

      await _databaseService.deleteTodo(id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hike deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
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

  Color _difficultyColor(int level) {
    switch (level) {
      case 1:
        return const Color(0xFF2E7D32);
      case 2:
        return const Color(0xFF1976D2);
      case 3:
        return const Color(0xFFFBC02D);
      case 4:
        return const Color(0xFFD32F2F);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Widget _chip({
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildHikeImage({String? imageBase64}) {
    Widget placeholder = Container(
      height: 160,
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
          height: 160,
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
    const Color activeColor = primary;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        } else if (index == 1) {
          // Đang ở Hike
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const SearchHikeScreen()),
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
