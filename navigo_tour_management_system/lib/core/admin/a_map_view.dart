import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'a_trip_details.dart';

class AdminMapView extends StatefulWidget {
  const AdminMapView({
    super.key,
    required this.tripTitle,
    required this.originCity,
    required this.destinationCity,
    required this.startDate,
    required this.endDate,
    required this.busType,
    required this.totalSeats,
    required this.pricePerSeat,
    this.coverImage,
    this.saveOnProceed = false,
  });

  final String tripTitle;
  final String originCity;
  final String destinationCity;
  final String startDate;
  final String endDate;
  final String busType;
  final int totalSeats;
  final double pricePerSeat;
  final Uint8List? coverImage;

  // true only when this screen is opened from the Create Trip form
  final bool saveOnProceed;

  @override
  State<AdminMapView> createState() => _AdminMapViewState();
}

class _AdminMapViewState extends State<AdminMapView> {
  bool _isSaving = false;

  // Save the trip to Firestore (collection: trips), then open Trip Details
  Future<void> _proceed() async {
    String? savedTripId;
    if (widget.saveOnProceed) {
      setState(() => _isSaving = true);
      try {
        final newTrip =
            await FirebaseFirestore.instance.collection('trips').add({
          'title': widget.tripTitle,
          'origin': widget.originCity,
          'destination': widget.destinationCity,
          'startDate': widget.startDate,
          'endDate': widget.endDate,
          'busType': widget.busType,
          'totalSeats': widget.totalSeats,
          'availableSeats': widget.totalSeats,
          'price': widget.pricePerSeat,
          'rating': 4.5,
          'status': 'active',
          'coverImage': (widget.coverImage != null &&
                  widget.coverImage!.length < 600000)
              ? base64Encode(widget.coverImage!)
              : null,
          'createdBy': FirebaseAuth.instance.currentUser?.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        savedTripId = newTrip.id;

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip saved successfully!')),
        );
      } catch (e) {
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save trip: $e')),
          );
        }
        return;
      }
      if (mounted) setState(() => _isSaving = false);
    }

    if (!mounted) return;
    if (savedTripId == null) {
      // Opened from Trip Details (View Route): just go back.
      Navigator.pop(context);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminTripDetails(tripId: savedTripId!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Map View',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Map Image Box
            Container(
              width: double.infinity,
              height: 400,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Image.asset('assets/images/Admin_map.png', fit: BoxFit.cover),
            ),
            const SizedBox(height: 20),

            // Route Analysis Section
            const Text(
              'ROUTE ANALYSIS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Total Distance:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Text(
              '882 km',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 15),

            // Info Boxes (Time and Speed)
            Row(
              children: [
                Expanded(
                  child: _buildInfoBox('Estimated Time', '15 Hours 22 min'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildInfoBox('Avg', '56 km/h'),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Proceed Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _proceed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade800,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Proceed',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBox(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}