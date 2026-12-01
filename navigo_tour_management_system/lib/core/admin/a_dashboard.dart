import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:navigo_tour_management_system/core/admin/admin_bottom_bar.dart';
import 'package:navigo_tour_management_system/core/admin/admin_top_bar.dart';
import 'package:navigo_tour_management_system/widgets/trip_image.dart';

import 'a_create_trip.dart';
import 'a_trip_details.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  static const Color primaryBlue = Color(0xFF0056D2);
  static const Color lightBlue = Color(0xFFDCE6FF);
  static const String _fallbackImage = 'assets/images/Goa_tour.jpg';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const AdminBottomBar(currentIndex: 0),
      body: SafeArea(
        child: Column(
          children: [
            const AdminTopBar(),
            Expanded(
              // Live list of trips from Firestore
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream:
                    FirebaseFirestore.instance.collection('trips').snapshots(),
                builder: (context, tripSnap) {
                  if (tripSnap.hasError) {
                    return const Center(
                      child: Text('Could not load trips. Check your internet.'),
                    );
                  }
                  if (!tripSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Newest trip first
                  final trips = tripSnap.data!.docs.toList()
                    ..sort((a, b) {
                      final Timestamp? ta = a.data()['createdAt'] as Timestamp?;
                      final Timestamp? tb = b.data()['createdAt'] as Timestamp?;
                      if (ta == null || tb == null) return 0;
                      return tb.compareTo(ta);
                    });

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Admin Overview',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Stat cards: trips count + revenue from bookings
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                title: 'Total Trips',
                                value: '${trips.length}',
                                icon: Icons.map_outlined,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StreamBuilder<
                                  QuerySnapshot<Map<String, dynamic>>>(
                                stream: FirebaseFirestore.instance
                                    .collection('bookings')
                                    .snapshots(),
                                builder: (context, bookSnap) {
                                  double revenue = 0;
                                  if (bookSnap.hasData) {
                                    for (final d in bookSnap.data!.docs) {
                                      final b = d.data();
                                      if (b['status'] == 'cancelled') continue;
                                      revenue +=
                                          (b['totalAmount'] as num?)
                                                  ?.toDouble() ??
                                              0;
                                    }
                                  }
                                  return _buildStatCard(
                                    title: 'Total Revenue',
                                    value: _formatMoney(revenue),
                                    icon: Icons.payments_outlined,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 26),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'Manage Active Trips',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        if (trips.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 30),
                            child: Center(
                              child: Text(
                                'No trips yet. Tap "Create New Trip" to add one.',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                          )
                        else
                          ...trips.map(
                            (doc) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildTripCard(doc.id, doc.data()),
                            ),
                          ),

                        const SizedBox(height: 8),

                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _openCreateTrip,
                            icon: const Icon(Icons.add, color: Colors.white),
                            label: const Text(
                              'Create New Trip',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryBlue,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateTrip,
        backgroundColor: const Color(0xFF3025F5),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // 45200 -> ₹45.2k, 800 -> ₹800
  String _formatMoney(double amount) {
    if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(1)}k';
    }
    return '₹${amount.toStringAsFixed(0)}';
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      height: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: primaryBlue, size: 22),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  // One trip card, built from a Firestore trip document
  Widget _buildTripCard(String tripId, Map<String, dynamic> trip) {
    final int total = (trip['totalSeats'] as num?)?.toInt() ?? 0;
    final int available = (trip['availableSeats'] as num?)?.toInt() ?? 0;
    final int booked = total - available;

    final bool isCancelled = trip['status'] == 'cancelled';
    final bool isFull = total > 0 && available == 0;
    final String status =
        isCancelled ? 'CANCELLED' : (isFull ? 'FULL' : 'ACTIVE');
    final Color statusColor = isCancelled
        ? Colors.red
        : (isFull ? Colors.orange : Colors.green);

    final String title = (trip['title'] ?? 'Untitled trip').toString();
    final String date = '${trip['startDate'] ?? ''} - ${trip['endDate'] ?? ''}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openTripDetails(tripId),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image(
                  image: tripImageProvider(
                    trip['coverImage'] as String?,
                    _fallbackImage,
                  ),
                  width: 65,
                  height: 62,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 65,
                      height: 62,
                      color: lightBlue,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.landscape_outlined,
                        color: primaryBlue,
                        size: 30,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      date,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withAlpha(30),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$booked/$total seats',
                style: const TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCreateTrip() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminCreateTrip()),
    );
  }

  void _openTripDetails(String tripId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminTripDetails(tripId: tripId)),
    );
  }
}