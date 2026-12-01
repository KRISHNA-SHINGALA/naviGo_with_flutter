import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:navigo_tour_management_system/core/passenger/p_tripsdetails.dart';
import 'package:navigo_tour_management_system/core/passenger/passenger_eticket_screen.dart';
import 'package:navigo_tour_management_system/resources/image.dart';
import 'package:navigo_tour_management_system/widgets/trip_image.dart';

// Shows the logged-in passenger's bookings from Firestore.
// upcoming: true  -> trips that have not ended yet
// upcoming: false -> trips whose end date is before today
class BookingsList extends StatelessWidget {
  const BookingsList({super.key, required this.upcoming});

  final bool upcoming;

  // Dates are saved as mm/dd/yyyy by the Create Trip screen
  DateTime? _parse(String? value) {
    try {
      final parts = (value ?? '').split('/');
      if (parts.length != 3) return null;
      return DateTime(
        int.parse(parts[2]),
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
    } catch (_) {
      return null;
    }
  }

  bool _isPast(Map<String, dynamic> b) {
    final end = _parse(b['endDate']?.toString());
    if (end == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return end.isBefore(today);
  }

  String _imageFor(String text) {
    final t = text.toLowerCase();
    if (t.contains('ujjain') || t.contains('mahakal')) {
      return AppImages.mahakaleshwar;
    }
    if (t.contains('manali') || t.contains('solang')) {
      return AppImages.solangValley;
    }
    return AppImages.jaswantThada;
  }

  // Open the full trip details for a booking
  Future<void> _openTrip(BuildContext context, Map<String, dynamic> b) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('trips')
          .doc(b['tripId'].toString())
          .get();

      if (!context.mounted) return;

      if (!snap.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This trip is no longer available.')),
        );
        return;
      }

      final data = snap.data()!;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Tripdetails(
            tripId: snap.id,
            trip: data,
            imageAsset: _imageFor('${data['destination']} ${data['title']}'),
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Widget _message(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return _message('Please log in to see your trips.');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _message('Could not load your bookings.');
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 50),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final docs = snapshot.data!.docs
            .where((d) => _isPast(d.data()) != upcoming)
            .toList();

        // Newest booking first
        docs.sort((a, b) {
          final ta = a.data()['createdAt'];
          final tb = b.data()['createdAt'];
          if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
          return 0;
        });

        if (docs.isEmpty) {
          return _message(
            upcoming
                ? 'No upcoming trips yet.\nBook one from Explore Trips!'
                : 'No past trips yet.',
          );
        }

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final doc in docs) _bookingCard(context, doc.id, doc.data()),
            ],
          ),
        );
      },
    );
  }

  Widget _bookingCard(
    BuildContext context,
    String id,
    Map<String, dynamic> b,
  ) {
    final int seats = (b['seats'] ?? 1) as int;
    final double total = ((b['totalAmount'] ?? 0) as num).toDouble();
    final bool cancelled = (b['status'] ?? '') == 'cancelled';
    final Color badge =
        cancelled ? Colors.red : (upcoming ? Colors.green : Colors.grey);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _TripThumb(
              tripId: b['tripId'].toString(),
              fallback: _imageFor('${b['destination']} ${b['tripTitle']}'),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badge.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  cancelled
                      ? 'CANCELLED'
                      : (upcoming
                          ? (b['status'] ?? 'confirmed').toString().toUpperCase()
                          : 'COMPLETED'),
                  style: TextStyle(
                    color: badge,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            (b['tripTitle'] ?? 'Trip').toString(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${b['startDate']} - ${b['endDate']}',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            '${b['origin']} → ${b['destination']}',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            '$seats seat(s)  •  ₹${total.toStringAsFixed(0)}  •  ${b['passengerName']}',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            'Booking ID: ${id.substring(0, 6).toUpperCase()}',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (upcoming) ...[
                Expanded(
                  child: _outlined('Trip Details', () => _openTrip(context, b)),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: _outlined('E-Ticket', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PassengerETicketScreen(
                        bookingId: id,
                        booking: b,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _outlined(String label, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.blue),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: Text(label, style: const TextStyle(color: Colors.blue, fontSize: 12)),
    );
  }
}

// Small picture on each booking card: the trip's own cover photo if it has one
class _TripThumb extends StatelessWidget {
  const _TripThumb({required this.tripId, required this.fallback});

  final String tripId;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('trips').doc(tripId).get(),
      builder: (context, snapshot) {
        final cover = snapshot.data?.data()?['coverImage'] as String?;
        return Image(
          image: tripImageProvider(cover, fallback),
          height: 90,
          width: 90,
          fit: BoxFit.cover,
        );
      },
    );
  }
}