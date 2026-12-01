import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// Passengers cancel their own tickets (seats return to the trip automatically),
// so this tab lists every cancelled booking for the admin's records.
class AdminCancelRequest extends StatelessWidget {
  const AdminCancelRequest({super.key});

  static const Color primaryBlue = Color(0xFF0056D2);

  String _shortId(String id) =>
      'NG${id.substring(0, id.length < 6 ? id.length : 6).toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('status', isEqualTo: 'cancelled')
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load cancellations.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs.toList()
            ..sort((a, b) {
              final Timestamp? ta = a.data()['createdAt'] as Timestamp?;
              final Timestamp? tb = b.data()['createdAt'] as Timestamp?;
              if (ta == null || tb == null) return 0;
              return tb.compareTo(ta);
            });

          return Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: Colors.red.withAlpha(30),
                      child: const Icon(Icons.cancel_outlined,
                          color: Colors.red, size: 28),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cancelled Bookings',
                              style: TextStyle(color: Colors.grey)),
                          SizedBox(height: 4),
                          Text(
                            'Seats are returned automatically',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${docs.length}',
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? const Center(child: Text('No cancelled bookings'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) =>
                            _card(docs[index].id, docs[index].data()),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(String id, Map<String, dynamic> b) {
    final num amount = (b['totalAmount'] as num?) ?? 0;
    final int seats = (b['seats'] as num?)?.toInt() ?? 0;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.red.withAlpha(20),
                  child:
                      const Icon(Icons.person_outline, color: Colors.red),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (b['passengerName'] ?? 'Unknown').toString(),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Booking ID: ${_shortId(id)}',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Cancelled',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _info(Icons.directions_bus, (b['tripTitle'] ?? '').toString()),
            _info(Icons.calendar_today, (b['startDate'] ?? '').toString()),
            _info(Icons.event_seat_outlined, '$seats seat(s) returned to trip'),
            _info(Icons.currency_rupee, 'Booking Amount: ₹$amount'),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: primaryBlue, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}