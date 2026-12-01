import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:navigo_tour_management_system/core/passenger/p_explore_trips.dart';
import 'package:navigo_tour_management_system/core/passenger/p_tripsdetails.dart';
import 'package:navigo_tour_management_system/core/passenger/passenger_bottom_bar.dart';
import 'package:navigo_tour_management_system/core/passenger/passenger_top_bar.dart';
import 'package:navigo_tour_management_system/resources/colors.dart';
import 'package:navigo_tour_management_system/resources/strings.dart';
import 'package:navigo_tour_management_system/widgets/trip_image.dart';
import 'passenger_profile_screen.dart';

class AppImages {
  static const String mahakaleshwar = 'assets/images/mahakaleshwar.jpg';
  static const String solangValley = 'assets/images/solang_valley.jpg';
  static const String jaswantThada = 'assets/images/jaswant_thada.jpg';
}

class PassDashboard extends StatefulWidget {
  const PassDashboard({super.key});

  @override
  State<PassDashboard> createState() => _PassDashboardState();
}

class _PassDashboardState extends State<PassDashboard> {
  String searchQuery = '';

  // Fallback picture for trips that have no cover photo saved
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: SafeArea(
          bottom: false,
          child: PassengerTopBar(
            onProfileTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PassengerProfileScreen(),
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: const PassengerBottomBar(currentIndex: 0),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: SizedBox(
                height: 42,
                child: TextField(
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value.trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: AppStrings.searchDestination,
                    hintStyle: const TextStyle(
                        fontSize: 14, color: AppColors.textSecondary),
                    prefixIcon: const Icon(Icons.search,
                        size: 21, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.searchBackground,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
            ),

            // Everything below is fed by the live "trips" collection
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream:
                  FirebaseFirestore.instance.collection('trips').snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: Text('Could not load trips.')),
                  );
                }
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final q = searchQuery.toLowerCase();

                // Active trips that match the search box, newest first
                final trips = snap.data!.docs.where((doc) {
                  final d = doc.data();
                  if ((d['status'] ?? 'active') != 'active') return false;
                  final text =
                      '${d['title']} ${d['origin']} ${d['destination']}'
                          .toLowerCase();
                  return text.contains(q);
                }).toList()
                  ..sort((a, b) {
                    final Timestamp? ta =
                        a.data()['createdAt'] as Timestamp?;
                    final Timestamp? tb =
                        b.data()['createdAt'] as Timestamp?;
                    if (ta == null || tb == null) return 0;
                    return tb.compareTo(ta);
                  });

                // One entry per destination for "Popular Destinations"
                final Map<String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>
                    byDestination = {};
                for (final t in trips) {
                  final dest = (t.data()['destination'] ?? '').toString();
                  if (dest.isEmpty) continue;
                  byDestination.putIfAbsent(dest, () => []).add(t);
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 19),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        AppStrings.upcomingTours,
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 220,
                      child: trips.isEmpty
                          ? const Center(child: Text('No tours available yet'))
                          : ListView(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              children: [
                                for (final t in trips) ...[
                                  _buildTourCard(t.id, t.data()),
                                  const SizedBox(width: 10),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: 15),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        AppStrings.popularDestinations,
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (byDestination.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(18),
                        child: Center(child: Text('No destinations found')),
                      )
                    else
                      for (final entry in byDestination.entries) ...[
                        _buildDestinationCard(entry.key, entry.value),
                        const SizedBox(height: 9),
                      ],
                    const SizedBox(height: 20),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTourCard(String tripId, Map<String, dynamic> d) {
    final String title = (d['title'] ?? '').toString();
    final String fallback = _imageFor('${d['destination']} $title');
    final String duration = '${d['startDate']} - ${d['endDate']}';
    final String route = '${d['origin'] ?? ''} to ${d['destination'] ?? ''}';
    final String price =
        '₹ ${((d['price'] ?? 0) as num).toDouble().toStringAsFixed(0)}';

    return Container(
      width: 230,
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFD5D5D5))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(10)),
            child: Image(
              image: tripImageProvider(d['coverImage'] as String?, fallback),
              width: double.infinity,
              height: 105,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 5),
                Row(children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 12, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(duration,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ),
                ]),
                const SizedBox(height: 5),
                Text(route,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(price,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                    SizedBox(
                      height: 30,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Tripdetails(
                                tripId: tripId,
                                trip: d,
                                imageAsset: fallback,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16))),
                        child: const Text('Book',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // One row per destination, using the newest trip's photo
  Widget _buildDestinationCard(
    String destination,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> trips,
  ) {
    final first = trips.first.data();
    double cheapest = double.infinity;
    for (final t in trips) {
      final p = ((t.data()['price'] ?? 0) as num).toDouble();
      if (p < cheapest) cheapest = p;
    }
    final String description =
        '${trips.length} trip${trips.length == 1 ? '' : 's'} available, '
        'from ₹${cheapest.toStringAsFixed(0)}';

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const PassengerExploreTrips(),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        height: 82,
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFFD4D4D4))),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image(
                  image: tripImageProvider(
                    first['coverImage'] as String?,
                    _imageFor('$destination ${first['title']}'),
                  ),
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(destination,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    Text(description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10,
                            height: 1.25,
                            color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}