import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminActiveBooking extends StatefulWidget {
  const AdminActiveBooking({super.key});

  @override
  State<AdminActiveBooking> createState() => _AdminActiveBookingState();
}

class _AdminActiveBookingState extends State<AdminActiveBooking> {
  final Color primaryBlue = const Color(0xFF0056D2);
  final TextEditingController searchController = TextEditingController();

  // Filter by payment: All / Paid / Pending
  String selectedStatus = 'All';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _shortId(String id) =>
      'NG${id.substring(0, id.length < 6 ? id.length : 6).toUpperCase()}';

  String _paymentLabel(Map<String, dynamic> b) {
    final p = (b['paymentStatus'] ?? 'pending').toString();
    return p == 'paid' ? 'Paid' : 'Pending';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('bookings').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load bookings.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final query = searchController.text.toLowerCase().trim();

          // Active = not cancelled. Newest first.
          final docs = snap.data!.docs.where((d) {
            final b = d.data();
            if (b['status'] == 'cancelled') return false;

            final matchesSearch =
                (b['passengerName'] ?? '').toString().toLowerCase().contains(query) ||
                    (b['tripTitle'] ?? '').toString().toLowerCase().contains(query) ||
                    _shortId(d.id).toLowerCase().contains(query);

            final matchesStatus =
                selectedStatus == 'All' || _paymentLabel(b) == selectedStatus;

            return matchesSearch && matchesStatus;
          }).toList()
            ..sort((a, b) {
              final Timestamp? ta = a.data()['createdAt'] as Timestamp?;
              final Timestamp? tb = b.data()['createdAt'] as Timestamp?;
              if (ta == null || tb == null) return 0;
              return tb.compareTo(ta);
            });

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search passenger, booking ID or trip',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: ['All', 'Paid', 'Pending'].map((status) {
                    final selected = selectedStatus == status;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(status),
                        selected: selected,
                        selectedColor: primaryBlue,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.black87,
                        ),
                        onSelected: (_) =>
                            setState(() => selectedStatus = status),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    const Text(
                      'Booking Records',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    Text('${docs.length} bookings'),
                  ],
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? const Center(child: Text('No bookings found'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) =>
                            _bookingCard(docs[index].id, docs[index].data()),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bookingCard(String id, Map<String, dynamic> b) {
    final String payment = _paymentLabel(b);
    final String name = (b['passengerName'] ?? 'Unknown').toString();
    final String trip = (b['tripTitle'] ?? '').toString();
    final String route = '${b['origin'] ?? ''} to ${b['destination'] ?? ''}';
    final String date = (b['startDate'] ?? '').toString();
    final String phone = (b['phone'] ?? '').toString();
    final int seats = (b['seats'] as num?)?.toInt() ?? 0;
    final num amount = (b['totalAmount'] as num?) ?? 0;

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
                  backgroundColor: primaryBlue.withAlpha(25),
                  child: Icon(Icons.person, color: primaryBlue),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Booking ID: ${_shortId(id)}',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'Confirmed',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _detailRow(Icons.directions_bus, trip),
            _detailRow(Icons.route_outlined, route),
            _detailRow(Icons.calendar_today, date),
            _detailRow(Icons.event_seat_outlined, '$seats seat(s)'),
            _detailRow(Icons.phone_outlined, phone),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '₹$amount',
                  style: TextStyle(
                    color: primaryBlue,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  'Payment: $payment',
                  style: TextStyle(
                    color: payment == 'Paid' ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => showDialog(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Booking Details'),
                    content: Text(
                      'Booking ID: ${_shortId(id)}\n'
                      'Passenger: $name\n'
                      'Age: ${b['age'] ?? '-'}\n'
                      'Phone: $phone\n'
                      'Trip: $trip\n'
                      'Route: $route\n'
                      'Date: $date\n'
                      'Seats: $seats\n'
                      'Amount: ₹$amount\n'
                      'Payment: $payment (${b['paymentMethod'] ?? 'not selected'})\n'
                      'Special request: ${(b['specialRequest'] ?? '').toString().isEmpty ? 'None' : b['specialRequest']}',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
                child: const Text('View Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF0056D2), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(color: Color(0xFF526477))),
          ),
        ],
      ),
    );
  }
}