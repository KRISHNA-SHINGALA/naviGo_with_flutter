import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:navigo_tour_management_system/core/admin/admin_top_bar.dart';
import 'package:navigo_tour_management_system/widgets/trip_image.dart';

import 'a_map_view.dart';

class AdminTripDetails extends StatefulWidget {
  const AdminTripDetails({super.key, required this.tripId});

  final String tripId;

  @override
  State<AdminTripDetails> createState() => _AdminTripDetailsState();
}

class _AdminTripDetailsState extends State<AdminTripDetails> {
  static const Color primaryBlue = Color(0xFF0056D2);
  static const Color lightBlue = Color(0xFFDCE6FF);
  static const String _fallbackImage = 'assets/images/Goa_tour.jpg';

  bool _busy = false;

  DocumentReference<Map<String, dynamic>> get _tripRef =>
      FirebaseFirestore.instance.collection('trips').doc(widget.tripId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: SafeArea(bottom: false, child: AdminTopBar()),
      ),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _tripRef.snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return const Center(child: Text('Could not load this trip.'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final trip = snap.data!.data();
            if (trip == null) {
              return const Center(child: Text('This trip no longer exists.'));
            }
            return _content(trip);
          },
        ),
      ),
    );
  }

  Widget _content(Map<String, dynamic> trip) {
    final int total = (trip['totalSeats'] as num?)?.toInt() ?? 0;
    final int available = (trip['availableSeats'] as num?)?.toInt() ?? 0;
    final bool cancelled = trip['status'] == 'cancelled';
    final String title = (trip['title'] ?? 'Untitled trip').toString();
    final String date = '${trip['startDate'] ?? ''} - ${trip['endDate'] ?? ''}';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image(
              image: tripImageProvider(
                trip['coverImage'] as String?,
                _fallbackImage,
              ),
              width: double.infinity,
              height: 190,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: double.infinity,
                height: 190,
                color: lightBlue,
                child: const Icon(Icons.landscape_outlined,
                    color: primaryBlue, size: 75),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
              if (cancelled)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'CANCELLED',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _infoRow(Icons.calendar_today_outlined, date),
          const SizedBox(height: 4),
          _infoRow(Icons.route_outlined,
              '${trip['origin'] ?? ''} to ${trip['destination'] ?? ''}'),
          const SizedBox(height: 4),
          _infoRow(Icons.directions_bus_outlined,
              (trip['busType'] ?? '').toString()),
          const SizedBox(height: 4),
          _infoRow(Icons.currency_rupee,
              '${trip['price'] ?? 0} per seat  |  $available seats left'),
          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AdminMapView(
                      tripTitle: title,
                      originCity: (trip['origin'] ?? '').toString(),
                      destinationCity: (trip['destination'] ?? '').toString(),
                      startDate: (trip['startDate'] ?? '').toString(),
                      endDate: (trip['endDate'] ?? '').toString(),
                      busType: (trip['busType'] ?? '').toString(),
                      totalSeats: total,
                      pricePerSeat: ((trip['price'] ?? 0) as num).toDouble(),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.map_outlined, size: 19),
              label: const Text('View Route',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryBlue,
                side: const BorderSide(color: primaryBlue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),

          // Booked passengers for THIS trip
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .where('tripId', isEqualTo: widget.tripId)
                .snapshots(),
            builder: (context, bSnap) {
              final docs = (bSnap.data?.docs ?? [])
                  .where((d) => d.data()['status'] != 'cancelled')
                  .toList();
              final int seatsBooked = docs.fold<int>(
                0,
                (sum, d) => sum + ((d.data()['seats'] as num?)?.toInt() ?? 0),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Booked Passengers',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('$seatsBooked/$total',
                            style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (!bSnap.hasData)
                    const Center(child: CircularProgressIndicator())
                  else if (docs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('No passengers have booked this trip yet.',
                          style: TextStyle(color: Colors.black54)),
                    )
                  else
                    for (final d in docs)
                      _buildPassengerCard(
                        name: (d.data()['passengerName'] ?? 'Unknown')
                            .toString(),
                        phone: (d.data()['phone'] ?? '').toString(),
                        seats: (d.data()['seats'] as num?)?.toInt() ?? 0,
                        bookingId: d.id,
                      ),
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          if (!cancelled)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _showCancelDialog,
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: Text(_busy ? 'Cancelling...' : 'Cancel Trip'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.black54),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ),
      ],
    );
  }

  Widget _buildPassengerCard({
    required String name,
    required String phone,
    required int seats,
    required String bookingId,
  }) {
    final String shortId =
        'NG${bookingId.substring(0, bookingId.length < 6 ? bookingId.length : 6).toUpperCase()}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          const Icon(Icons.person, size: 23, color: Colors.black),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 3),
                Text(phone,
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                const SizedBox(height: 3),
                Text('Booking ID: $shortId  |  $seats seat(s)',
                    style:
                        const TextStyle(fontSize: 10, color: Colors.black54)),
              ],
            ),
          ),
          const Icon(Icons.check_circle_outline,
              color: Colors.green, size: 21),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Trip?'),
        content: const Text(
          'This cancels the trip and all of its bookings. '
          'Passengers will no longer see it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('No, Keep it',
                style: TextStyle(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _cancelTrip();
            },
            child:
                const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Mark the trip cancelled and cancel every active booking on it
  Future<void> _cancelTrip() async {
    setState(() => _busy = true);
    try {
      final db = FirebaseFirestore.instance;
      final bookings =
          await db.collection('bookings').where('tripId', isEqualTo: widget.tripId).get();

      final batch = db.batch();
      batch.update(_tripRef, {'status': 'cancelled'});
      for (final d in bookings.docs) {
        if (d.data()['status'] != 'cancelled') {
          batch.update(d.reference, {'status': 'cancelled'});
        }
      }
      await batch.commit();

      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip is cancelled.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not cancel trip: $e')),
      );
    }
  }
}