import 'package:flutter/material.dart';
import 'booking_list.dart';

class PUpcoming extends StatelessWidget {
  const PUpcoming({super.key});

  @override
  Widget build(BuildContext context) {
    return const BookingsList(upcoming: true);
  }
}