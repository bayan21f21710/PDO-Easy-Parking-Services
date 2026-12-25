
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'FirestoreService.dart';
import 'LoginActivity.dart';

class AdminActivity extends StatefulWidget {
  final int userId;
  final String userName;

  const AdminActivity({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<AdminActivity> createState() => _AdminActivityState();
}

class _AdminActivityState extends State<AdminActivity> {
  List<Map<String, dynamic>> allBookings = [];

  int totalBookings = 0;
  double totalRevenue = 0;
  bool isLoading = true;
  bool isResetting = false;

  final Set<String> deletingBookings = {};

  @override
  void initState() {
    super.initState();
    loadAdminData();
  }

  // Load all bookings from Firestore
  Future<void> loadAdminData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final bookings =
      await FirestoreService.instance.getAllBookings();

      double revenue = 0;

      for (var booking in bookings) {
        revenue +=
            (booking['totalAmount'] as num).toDouble();
      }

      if (!mounted) return;

      setState(() {
        allBookings = bookings;
        totalBookings = bookings.length;
        totalRevenue = revenue;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading data: $e'),
        ),
      );
    }
  }

  // Delete one booking
  void confirmDelete(Map<String, dynamic> booking) {
    final firestoreId =
    booking['firestoreId']?.toString();

    if (firestoreId == null || firestoreId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking ID is missing.'),
        ),
      );
      return;
    }

    final bookingNumber = firestoreId.substring(
      0,
      firestoreId.length < 8 ? firestoreId.length : 8,
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Booking'),
          content: Text(
            'Are you sure you want to delete booking #$bookingNumber?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: deletingBookings.contains(firestoreId)
                  ? null
                  : () async {
                setState(() {
                  deletingBookings.add(firestoreId);
                });

                try {
                  await FirestoreService.instance
                      .deleteBooking(firestoreId);

                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  setState(() {
                    deletingBookings.remove(firestoreId);
                  });

                  await loadAdminData();

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Booking deleted successfully!',
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;

                  setState(() {
                    deletingBookings.remove(firestoreId);
                  });

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Error deleting booking: $e',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Reset all bookings
  Future<void> resetBookings() async {
    if (isResetting) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset All Bookings'),
          content: const Text(
            'Are you sure you want to delete all bookings?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() {
      isResetting = true;
    });

    try {
      await FirestoreService.instance.resetBookings();

      if (!mounted) return;

      setState(() {
        allBookings = [];
        totalBookings = 0;
        totalRevenue = 0;
        isResetting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All bookings have been deleted!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isResetting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error resetting bookings: $e'),
        ),
      );
    }
  }

  // Logout from Firebase
  Future<void> logout() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginActivity(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout error: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDO Admin Dashboard'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh: loadAdminData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(
              Icons.admin_panel_settings,
              size: 75,
              color: Colors.blue,
            ),

            const SizedBox(height: 10),

            Text(
              'Welcome, ${widget.userName}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            // Total bookings
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.book_online,
                  color: Colors.blue,
                  size: 35,
                ),
                title: const Text('Total Bookings'),
                trailing: Text(
                  '$totalBookings',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Total revenue
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.payments,
                  color: Colors.green,
                  size: 35,
                ),
                title: const Text('Total Revenue'),
                trailing: Text(
                  '${totalRevenue.toStringAsFixed(2)} OMR',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'All Employees Bookings',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (allBookings.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No bookings available',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              )
            else
              ...allBookings.map((booking) {
                final email =
                    booking['userEmail']?.toString() ??
                        'Not available';

                final phone =
                    booking['userPhone']?.toString() ??
                        'Not available';

                final firestoreId =
                    booking['firestoreId']?.toString() ?? '';

                final bookingNumber = firestoreId.isEmpty
                    ? 'N/A'
                    : firestoreId.substring(
                  0,
                  firestoreId.length < 8
                      ? firestoreId.length
                      : 8,
                );

                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.only(
                    bottom: 12,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.person,
                              color: Colors.blue,
                              size: 30,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                booking['customerName']
                                    ?.toString() ??
                                    'Not available',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Text('Booking ID: $bookingNumber'),
                        Text('Email: $email'),
                        Text('Phone: $phone'),

                        const Divider(),

                        Text(
                          'Vehicle: ${booking['vehicleType'] ?? 'Not available'}',
                        ),
                        Text(
                          'Plate Number: ${booking['plateNumber'] ?? 'Not available'}',
                        ),

                        const SizedBox(height: 5),

                        Text(
                          'Parking Slot: ${booking['slotNumber'] ?? 'Not available'}',
                        ),
                        Text(
                          'Parking Date: ${booking['parkingDate'] ?? 'Not available'}',
                        ),
                        Text(
                          'Start Time: ${booking['startTime'] ?? 'Not available'}',
                        ),
                        Text(
                          'End Time: ${booking['endTime'] ?? 'Not available'}',
                        ),
                        Text(
                          'Number of Days: ${booking['numberOfDays'] ?? 0}',
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Total Amount: ${((booking['totalAmount'] as num?) ?? 0).toStringAsFixed(2)} OMR',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed:
                            firestoreId.isEmpty ||
                                deletingBookings
                                    .contains(firestoreId)
                                ? null
                                : () {
                              confirmDelete(booking);
                            },
                            icon: const Icon(Icons.delete),
                            label: const Text(
                              'Delete Booking',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 15),

            // Refresh button
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : loadAdminData,
                icon: const Icon(Icons.refresh),
                label: const Text('REFRESH DATA'),
              ),
            ),

            const SizedBox(height: 12),

            // Reset all bookings
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: isResetting ? null : resetBookings,
                icon: const Icon(Icons.delete_forever),
                label: Text(
                  isResetting
                      ? 'RESETTING...'
                      : 'RESET ALL BOOKINGS',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
