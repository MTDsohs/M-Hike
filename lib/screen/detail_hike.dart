import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../service/database/database_service.dart';
import 'observations_screen.dart';

// Palette giống các màn khác
const Color kBgTop = Color(0xFF6BCB5F);
const Color kBgBottom = Color(0xFFE89A4A);
const Color kPrimary = Color(0xFF41B75B);
const Color kTitleBlue = Color(0xFF15418C);

class DetailHikePage extends StatefulWidget {
  final String id;
  final String name;
  final String description;
  final String locationOfHike;
  final int levelOfHike;
  final int lengthOfHike; // mét
  final Timestamp date;
  final bool parkingAvailable;
  final String createdAccount;
  final String? imageBase64;

  const DetailHikePage({
    super.key,
    required this.id,
    required this.name,
    required this.description,
    required this.locationOfHike,
    required this.levelOfHike,
    required this.lengthOfHike,
    required this.date,
    required this.parkingAvailable,
    required this.createdAccount,
    this.imageBase64,
  });

  @override
  State<DetailHikePage> createState() => _DetailHikePageState();
}

class _DetailHikePageState extends State<DetailHikePage> {
  final DatabaseService _databaseService = DatabaseService();

  DateTime? _date;
  Uint8List? _imageBytes;

  @override
  void initState() {
    super.initState();
    _date = widget.date.toDate();
    if (widget.imageBase64 != null &&
        widget.imageBase64!.isNotEmpty) {
      try {
        _imageBytes = base64Decode(widget.imageBase64!);
      } catch (_) {
        _imageBytes = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F1DE),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderImage(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [
                    _buildInfoCard(),
                    const SizedBox(height: 12),
                    _buildObservationsCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========= HEADER IMAGE =========
  Widget _buildHeaderImage() {
    Widget placeholder = Container(
      height: 220,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kBgTop, kBgBottom],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );

    Widget imageWidget;
    if (_imageBytes != null) {
      imageWidget = Image.memory(
        _imageBytes!,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else {
      imageWidget = placeholder;
    }

    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          child: imageWidget,
        ),
        Positioned(
          top: 12,
          left: 12,
          child: CircleAvatar(
            backgroundColor: Colors.black.withOpacity(0.4),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ],
    );
  }

  // ========= MAIN INFO CARD (như hình) =========
  Widget _buildInfoCard() {
    final lengthKm = widget.lengthOfHike / 1000.0;
    final difficultyLabel = _levelToDifficulty(widget.levelOfHike);
    final DateTime date = _date ?? widget.date.toDate();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF4E7C7), // nền be vàng nhạt
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + location
          Text(
            widget.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.person_pin_circle,
                  size: 18, color: Colors.green),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.locationOfHike,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Date
          Row(
            children: [
              const Icon(Icons.date_range,
                  size: 18, color: Colors.redAccent),
              const SizedBox(width: 6),
              Text(
                DateFormat("MMMM d, yyyy").format(date),
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Length
          Row(
            children: [
              const Icon(Icons.straighten,
                  size: 18, color: Colors.brown),
              const SizedBox(width: 6),
              Text(
                "${lengthKm.toStringAsFixed(1)} kilometres",
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Parking
          Row(
            children: [
              const Icon(Icons.local_parking,
                  size: 18, color: Colors.orange),
              const SizedBox(width: 6),
              Text(
                widget.parkingAvailable
                    ? "Parking Available"
                    : "No Parking",
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Description + difficulty chip
          Row(
            children: [
              const Text(
                "Description",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: kTitleBlue,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF4B4BD0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  difficultyLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.description,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // ========= OBSERVATIONS CARD =========
  Widget _buildObservationsCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('observations')
                  .where('hikeId', isEqualTo: widget.id)
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.hasData
                    ? snapshot.data!.docs.length
                    : 0;
                return Text(
                  "Observations ($count)",
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: kTitleBlue,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _buildObservationsList(),
          const SizedBox(height: 12),
          Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ObservationsScreen(
                      hikeId: widget.id,
                      hikeName: widget.name,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 36, vertical: 6),
              ),
              child: const Text(
                "+ Add",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildObservationsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('observations')
          .where('hikeId', isEqualTo: widget.id)
          .orderBy('time')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Text(
            "No observations yet.",
            style: TextStyle(fontSize: 13, color: Colors.grey),
          );
        }
        final docs = snapshot.data!.docs;
        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final String observation =
                (data['observation'] as String?) ?? '';
            final String comment =
                (data['comment'] as String?) ?? '';
            final String weather =
                (data['weather'] as String?) ?? '';
            final String animals =
                (data['animals'] as String?) ?? '';
            final String trailCondition =
                (data['trailCondition'] as String?) ?? '';
            final Timestamp ts =
                (data['time'] as Timestamp?) ?? Timestamp.now();
            final DateTime time = ts.toDate();

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFB9F6CA), // xanh lá nhạt
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    observation,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                  if (weather.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "Weather: $weather",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                  if (animals.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "Animal sightings: $animals",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                  if (trailCondition.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "Trail condition: $trailCondition",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                  if (comment.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      comment,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    DateFormat("HH:mm:ss  dd/MM/yyyy").format(time),
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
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
}
