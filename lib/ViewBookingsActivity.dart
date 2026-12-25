
import 'package:flutter/material.dart';
import 'BookingData.dart';
import 'FirestoreService.dart';

class ViewBookingsActivity extends StatefulWidget {
  final int userId;

  const ViewBookingsActivity({
    super.key,
    required this.userId,
  });

  @override
  State<ViewBookingsActivity> createState() =>
      _ViewBookingsActivityState();
}

class _ViewBookingsActivityState
    extends State<ViewBookingsActivity> {

  List<BookingData> bookings = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  // Load only the current employee's bookings from Firestore.
  Future<void> loadBookings() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final data =
      await FirestoreService.instance.getMyBookings();

      final loadedBookings = data.map((item) {
        return BookingData(
          firestoreId: item['firestoreId']?.toString(),

          customerName:
          item['customerName']?.toString() ?? '',

          vehicleType:
          item['vehicleType']?.toString() ?? '',

          plateNumber:
          item['plateNumber']?.toString() ?? '',

          parkingDate:
          item['parkingDate']?.toString() ?? '',

          numberOfDays:
          (item['numberOfDays'] as num?)?.toInt() ?? 1,

          totalAmount:
          (item['totalAmount'] as num?)?.toDouble() ?? 0.0,

          startTime:
          item['startTime']?.toString() ?? '',

          endTime:
          item['endTime']?.toString() ?? '',

          slotNumber:
          item['slotNumber']?.toString() ?? '',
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
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDO - My Bookings'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadBookings,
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
          'No bookings available',
          style: TextStyle(fontSize: 18),
        ),
      )

          : ListView.builder(
        padding: const EdgeInsets.all(15),
        itemCount: bookings.length,

        itemBuilder: (context, index) {
          final booking = bookings[index];

          final bookingNumber =
          booking.firestoreId != null
              ? booking.firestoreId!
              .substring(
            0,
            booking.firestoreId!.length > 8
                ? 8
                : booking.firestoreId!.length,
          )
              : 'N/A';

          return Card(
            elevation: 3,
            margin: const EdgeInsets.only(
              bottom: 15,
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
                        Icons.local_parking,
                        color: Colors.blue,
                        size: 28,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          'Booking #$bookingNumber',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 25),

                  Text(
                    'Employee: ${booking.customerName}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'Vehicle: ${booking.vehicleType}',
                  ),

                  Text(
                    'Plate Number: ${booking.plateNumber}',
                  ),

                  const Divider(height: 25),

                  const Text(
                    'Parking Details',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Parking Slot: ${booking.slotNumber.isEmpty ? 'Not specified' : booking.slotNumber}',
                  ),

                  Text(
                    'Parking Date: ${booking.parkingDate}',
                  ),

                  Text(
                    'Start Time: ${booking.startTime.isEmpty ? 'Not specified' : booking.startTime}',
                  ),

                  Text(
                    'End Time: ${booking.endTime.isEmpty ? 'Not specified' : booking.endTime}',
                  ),

                  Text(
                    'Number of Days: ${booking.numberOfDays}',
                  ),

                  const Divider(height: 25),

                  Text(
                    'Total Amount: ${booking.totalAmount.toStringAsFixed(2)} OMR',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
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
