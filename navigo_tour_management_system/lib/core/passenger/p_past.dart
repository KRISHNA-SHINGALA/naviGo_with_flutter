import 'package:flutter/material.dart';
import 'booking_list.dart';

class PPastTrips extends StatelessWidget {
  const PPastTrips({super.key});

  @override
  Widget build(BuildContext context) {
    return const BookingsList(upcoming: false);
  }
}