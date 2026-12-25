
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'BookingActivity.dart';
import 'ViewBookingsActivity.dart';
import 'UpdateBookingActivity.dart';
import 'DeleteBookingActivity.dart';
import 'LoginActivity.dart';

class DashboardActivity extends StatelessWidget {
  final int userId;
  final String userName;

  const DashboardActivity({
    super.key,
    required this.userId,
    required this.userName,
  });

  // Logout from Firebase
  Future<void> logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginActivity(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout error: $e'),
        ),
      );
    }
  }

  // Close the application
  Future<void> closeApp(BuildContext context) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Close Application'),
          content: const Text(
            'Are you sure you want to close the application?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Easy Parking'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => logout(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, $userName!',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Manage your parking bookings easily.',
              style: TextStyle(fontSize: 16),
            ),

            const SizedBox(height: 30),

            dashboardButton(
              context,
              'Add New Booking',
              Icons.add_circle,
              Colors.green,
            ),

            dashboardButton(
              context,
              'View Bookings',
              Icons.list_alt,
              Colors.blue,
            ),

            dashboardButton(
              context,
              'Update Booking',
              Icons.edit,
              Colors.orange,
            ),

            dashboardButton(
              context,
              'Delete Booking',
              Icons.delete,
              Colors.red,
            ),

            const Spacer(),

            // Close Application Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () => closeApp(context),
                icon: const Icon(Icons.exit_to_app),
                label: const Text(
                  'CLOSE APP',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget dashboardButton(
      BuildContext context,
      String title,
      IconData icon,
      Color color,
      ) {
    return Container(
      width: double.infinity,
      height: 65,
      margin: const EdgeInsets.only(bottom: 15),
      child: ElevatedButton.icon(
        onPressed: () {
          if (title == 'Add New Booking') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BookingActivity(
                  userId: userId,
                ),
              ),
            );
          } else if (title == 'View Bookings') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ViewBookingsActivity(
                  userId: userId,
                ),
              ),
            );
          } else if (title == 'Update Booking') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UpdateBookingActivity(
                  userId: userId,
                ),
              ),
            );
          } else if (title == 'Delete Booking') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DeleteBookingActivity(
                  userId: userId,
                ),
              ),
            );
          }
        },
        icon: Icon(icon),
        label: Text(title),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 17),
        ),
      ),
    );
  }
}
