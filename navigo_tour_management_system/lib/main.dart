// import 'package:flutter/material.dart';
// //import 'package:navigo_tour_management_system/core/admin/admin_profile_screen.dart';
// //import 'package:navigo_tour_management_system/core/admin/a_dashboard.dart';
// // import 'package:navigo_tour_management_system/core/admin/a_dashboard.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_dashboard.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_map_view.dart';
// //import 'package:navigo_tour_management_system/core/admin/admin_main_layout.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_dashboard.dart';
// // import 'package:navigo_tour_management_system/core/passenger/p_explore_trips.dart';
// // import 'package:navigo_tour_management_system/core/passenger/p_dashboard.dart';
// //import 'package:navigo_tour_management_system/core/admin/a_activebooking&cancelreq.dart';
// // import 'package:navigo_tour_management_system/core/admin/a_dashboard.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_map_view.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_tripsdetails.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_booking.dart';
// //import 'package:navigo_tour_management_system/core/passenger/p_payment.dart';
// //import 'package:navigo_tour_management_system/core/admin/a_history&report.dart';
// //import 'package:navigo_tour_management_system/core/auth/login_screen.dart';
// import 'package:navigo_tour_management_system/core/common/splash_screen.dart';
// // import 'package:navigo_tour_management_system/core/passenger/passenger_eticket_screen.dart';
// // import 'package:navigo_tour_management_system/core/passenger/passenger_profile_screen.dart';
// // import 'package:navigo_tour_management_system/core/passenger/p_upcoming&past.dart';

// void main() {
//   runApp(const NaviGoApp());
// }

// class NaviGoApp extends StatelessWidget {
//   const NaviGoApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       home: const SplashScreen(), // Set the initial screen to SplashScreen
//     );
//   }
// }



// //https://learn.allysoftsolutions.com/practicies/flutter-firestore-shopping-cart.html

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:navigo_tour_management_system/firebase_options.dart';
import 'package:navigo_tour_management_system/core/common/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const NaviGoApp());
}

class NaviGoApp extends StatelessWidget {
  const NaviGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}