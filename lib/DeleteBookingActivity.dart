
import 'package:flutter/material.dart';
import 'BookingData.dart';
import 'FirestoreService.dart';

class DeleteBookingActivity extends StatefulWidget {
  final int userId;

  const DeleteBookingActivity({
    super.key,
    required this.userId,
  });

  @override
  State<DeleteBookingActivity> createState() =>
      _DeleteBookingActivityState();
}

class _DeleteBookingActivityState
    extends State<DeleteBookingActivity> {
  List<BookingData> bookings = [];
  bool isLoading = true;
  final Set<String> deletingBookings = {};

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  // Load only the current employee's bookings from Firestore
  Future<void> loadBookings() async {
    try {
      final data =
      await FirestoreService.instance.getMyBookings();

      final loadedBookings = data.map((item) {
        return BookingData(
          firestoreId: item['firestoreId'] as String?,
          customerName: item['customerName'] ?? '',
          vehicleType: item['vehicleType'] ?? '',
          plateNumber: item['plateNumber'] ?? '',
          parkingDate: item['parkingDate'] ?? '',
          numberOfDays: (item['numberOfDays'] as num).toInt(),
          totalAmount:
          (item['totalAmount'] as num).toDouble(),
          startTime: item['startTime'] ?? '',
          endTime: item['endTime'] ?? '',
          slotNumber: item['slotNumber'] ?? '',
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        bookings = loadedBookings;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading bookings: $e'),
        ),
      );
    }
  }

  // Confirm before deleting
  void confirmDelete(BookingData booking) {
    final firestoreId = booking.firestoreId;

    if (firestoreId == null || firestoreId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking ID is missing.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Booking'),
          content: Text(
            'Are you sure you want to delete booking #${firestoreId.substring(0, firestoreId.length < 8 ? firestoreId.length : 8)}?',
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
                    bookings.removeWhere(
                          (item) =>
                      item.firestoreId == firestoreId,
                    );
                    deletingBookings.remove(firestoreId);
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Booking deleted successfully!',
                      ),
                    ),
                  );
                } catch (e) {
                  if (mounted) {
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
                }
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDO - Delete Booking'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadBookings,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : bookings.isEmpty
          ? const Center(
        child: Text(
          'No bookings available to delete',
          style: TextStyle(fontSize: 18),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(15),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = bookings[index];
          final firestoreId = booking.firestoreId ?? '';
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
            margin: const EdgeInsets.only(bottom: 15),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'Booking #$bookingNumber',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Employee: ${booking.customerName}',
                  ),
                  Text(
                    'Vehicle: ${booking.vehicleType}',
                  ),
                  Text(
                    'Plate Number: ${booking.plateNumber}',
                  ),
                  Text(
                    'Parking Slot: ${booking.slotNumber}',
                  ),
                  Text(
                    'Date: ${booking.parkingDate}',
                  ),
                  Text(
                    'Start Time: ${booking.startTime}',
                  ),
                  Text(
                    'End Time: ${booking.endTime}',
                  ),
                  Text(
                    'Number of Days: ${booking.numberOfDays}',
                  ),
                  Text(
                    'Total Amount: ${booking.totalAmount.toStringAsFixed(2)} OMR',
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: deletingBookings
                          .contains(firestoreId)
                          ? null
                          : () {
                        confirmDelete(booking);
                      },
                      icon: const Icon(Icons.delete),
                      label: const Text('Delete Booking'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
