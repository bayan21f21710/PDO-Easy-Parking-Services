
import 'package:flutter/material.dart';
import 'BookingData.dart';
import 'FirestoreService.dart';

class UpdateBookingActivity extends StatefulWidget {
  final int userId;

  const UpdateBookingActivity({
    super.key,
    required this.userId,
  });

  @override
  State<UpdateBookingActivity> createState() =>
      _UpdateBookingActivityState();
}

class _UpdateBookingActivityState
    extends State<UpdateBookingActivity> {
  List<BookingData> bookings = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  // Load employee bookings from Firestore.
  Future<void> loadBookings() async {
    setState(() {
      isLoading = true;
    });

    try {
      final data =
      await FirestoreService.instance.getMyBookings();

      final loadedBookings = data.map((item) {
        return BookingData(
          firestoreId: item['firestoreId']?.toString(),
          customerName: item['customerName']?.toString() ?? '',
          vehicleType: item['vehicleType']?.toString() ?? '',
          plateNumber: item['plateNumber']?.toString() ?? '',
          parkingDate: item['parkingDate']?.toString() ?? '',
          numberOfDays:
          (item['numberOfDays'] as num?)?.toInt() ?? 1,
          totalAmount:
          (item['totalAmount'] as num?)?.toDouble() ?? 0.0,
          startTime: item['startTime']?.toString() ?? '',
          endTime: item['endTime']?.toString() ?? '',
          slotNumber: item['slotNumber']?.toString() ?? '',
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

  Future<void> openEditScreen(BookingData booking) async {
    if (booking.firestoreId == null ||
        booking.firestoreId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking ID is missing.'),
        ),
      );
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditBookingPage(
          booking: booking,
          userId: widget.userId,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await loadBookings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDO - Update Booking'),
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
          'No bookings available to update',
          style: TextStyle(fontSize: 18),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(15),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = bookings[index];

          return Card(
            elevation: 3,
            margin: const EdgeInsets.only(bottom: 15),
            child: ListTile(
              leading: const Icon(
                Icons.local_parking,
                color: Colors.blue,
              ),
              title: Text(booking.customerName),
              subtitle: Text(
                '${booking.vehicleType} - '
                    '${booking.plateNumber}\n'
                    'Slot: ${booking.slotNumber.isEmpty ? 'Not specified' : booking.slotNumber}\n'
                    'Date: ${booking.parkingDate}',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.edit),
              onTap: () {
                openEditScreen(booking);
              },
            ),
          );
        },
      ),
    );
  }
}

class EditBookingPage extends StatefulWidget {
  final BookingData booking;
  final int userId;

  const EditBookingPage({
    super.key,
    required this.booking,
    required this.userId,
  });

  @override
  State<EditBookingPage> createState() =>
      _EditBookingPageState();
}

class _EditBookingPageState extends State<EditBookingPage> {
  static const int maxBookingDays = 50;

  late TextEditingController nameController;
  late TextEditingController plateController;
  late TextEditingController daysController;

  String? selectedVehicle;
  String? selectedSlot;

  DateTime? selectedDate;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  double totalAmount = 0;
  bool isSaving = false;

  final List<String> vehicles = [
    'BMW',
    'Toyota',
    'Mercedes-Benz',
    'Nissan',
    'Hyundai',
    'Honda',
    'Kia',
    'Other',
  ];

  final List<String> parkingSlots = List.generate(
    20,
        (index) => 'P${(index + 1).toString().padLeft(2, '0')}',
  );

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  TimeOfDay? parseTime(String value) {
    try {
      if (value.isEmpty) return null;

      final parts = value.split(':');

      return TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.booking.customerName,
    );

    plateController = TextEditingController(
      text: widget.booking.plateNumber,
    );

    daysController = TextEditingController(
      text: widget.booking.numberOfDays.toString(),
    );

    selectedVehicle = widget.booking.vehicleType;

    if (parkingSlots.contains(widget.booking.slotNumber)) {
      selectedSlot = widget.booking.slotNumber;
    }

    try {
      final parts = widget.booking.parkingDate.split('/');

      if (parts.length == 3) {
        selectedDate = DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      }
    } catch (_) {
      selectedDate = null;
    }

    startTime = parseTime(widget.booking.startTime);
    endTime = parseTime(widget.booking.endTime);

    totalAmount = widget.booking.totalAmount;
  }

  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  Future<void> chooseStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: startTime ?? TimeOfDay.now(),
    );

    if (time != null && mounted) {
      setState(() {
        startTime = time;
      });
    }
  }

  Future<void> chooseEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: endTime ?? startTime ?? TimeOfDay.now(),
    );

    if (time != null && mounted) {
      setState(() {
        endTime = time;
      });
    }
  }

  // Calculate booking amount.
  void calculate() {
    final days = int.tryParse(daysController.text) ?? 0;

    if (days < 1 || days > maxBookingDays) {
      setState(() {
        totalAmount = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a valid number of days (1-50)',
          ),
        ),
      );
      return;
    }

    setState(() {
      totalAmount = days * 2.0;
    });
  }

  // Update booking in Firestore.
  Future<void> updateBooking() async {
    if (isSaving) return;

    final days = int.tryParse(daysController.text) ?? 0;

    if (days < 1 || days > maxBookingDays) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Booking duration must be between 1 and 50 days',
          ),
        ),
      );
      return;
    }

    if (nameController.text.trim().isEmpty ||
        selectedVehicle == null ||
        plateController.text.trim().isEmpty ||
        selectedDate == null ||
        selectedSlot == null ||
        startTime == null ||
        endTime == null ||
        totalAmount != days * 2.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please complete all fields and calculate amount',
          ),
        ),
      );
      return;
    }

    final startMinutes =
        startTime!.hour * 60 + startTime!.minute;

    final endMinutes =
        endTime!.hour * 60 + endTime!.minute;

    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time'),
        ),
      );
      return;
    }

    final firestoreId = widget.booking.firestoreId;

    if (firestoreId == null || firestoreId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking ID is missing'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    final start = formatTime(startTime!);
    final end = formatTime(endTime!);

    try {
      // Check availability for every day in the booking.
      for (int i = 0; i < days; i++) {
        final bookingDay = selectedDate!.add(
          Duration(days: i),
        );

        final available =
        await FirestoreService.instance.isSlotAvailable(
          parkingDate: formatDate(bookingDay),
          startTime: start,
          endTime: end,
          slotNumber: selectedSlot!,
          excludeFirestoreId: firestoreId,
        );

        if (!available) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${selectedSlot!} is already booked on '
                    '${formatDate(bookingDay)} at this time',
              ),
            ),
          );

          return;
        }
      }

      final updatedBooking = BookingData(
        id: widget.booking.id,
        firestoreId: firestoreId,
        customerName: nameController.text.trim(),
        vehicleType: selectedVehicle!,
        plateNumber: plateController.text.trim(),
        parkingDate: formatDate(selectedDate!),
        numberOfDays: days,
        totalAmount: days * 2.0,
        startTime: start,
        endTime: end,
        slotNumber: selectedSlot!,
      );

      await FirestoreService.instance.updateBooking(
        firestoreId,
        updatedBooking,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating booking: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    plateController.dispose();
    daysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Booking'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Employee Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),

            const SizedBox(height: 18),

            DropdownButtonFormField<String>(
              initialValue: selectedVehicle,
              decoration: const InputDecoration(
                labelText: 'Vehicle Type',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.directions_car),
              ),
              items: vehicles.map((vehicle) {
                return DropdownMenuItem<String>(
                  value: vehicle,
                  child: Text(vehicle),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedVehicle = value;
                });
              },
            ),

            const SizedBox(height: 18),

            TextField(
              controller: plateController,
              decoration: const InputDecoration(
                labelText: 'Car Plate Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.confirmation_number),
              ),
            ),

            const SizedBox(height: 18),

            DropdownButtonFormField<String>(
              initialValue: selectedSlot,
              decoration: const InputDecoration(
                labelText: 'Parking Slot',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.local_parking),
              ),
              items: parkingSlots.map((slot) {
                return DropdownMenuItem<String>(
                  value: slot,
                  child: Text(slot),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedSlot = value;
                });
              },
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: chooseDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  selectedDate == null
                      ? 'Select Parking Date'
                      : formatDate(selectedDate!),
                ),
              ),
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: chooseStartTime,
                icon: const Icon(Icons.access_time),
                label: Text(
                  startTime == null
                      ? 'Select Start Time'
                      : 'Start: ${formatTime(startTime!)}',
                ),
              ),
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: chooseEndTime,
                icon: const Icon(Icons.access_time_filled),
                label: Text(
                  endTime == null
                      ? 'Select End Time'
                      : 'End: ${formatTime(endTime!)}',
                ),
              ),
            ),

            const SizedBox(height: 18),

            TextField(
              controller: daysController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Number of Days (Maximum 50)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.date_range),
              ),
              onChanged: (value) {
                setState(() {
                  totalAmount = 0;
                });
              },
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: calculate,
                child: const Text('CALCULATE'),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Total Amount: ${totalAmount.toStringAsFixed(2)} OMR',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isSaving ? null : updateBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                child: isSaving
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text('UPDATE BOOKING'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
